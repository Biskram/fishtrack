import 'dotenv/config';
import { prisma } from '../prisma.js';
import { HttpError } from '../utils/httpError.js';
function sleep(ms) {
    return new Promise((r) => setTimeout(r, ms));
}
function parseArgs() {
    const args = process.argv.slice(2);
    const get = (key, fallback) => {
        const idx = args.indexOf(`--${key}`);
        if (idx === -1)
            return fallback;
        return args[idx + 1] ?? fallback;
    };
    const bbox = get('bbox', '49.0,14.0,54.9,24.2'); // PL approx: south,west,north,east
    const step = Number(get('step', '0.6')); // degrees
    const delayMs = Number(get('delayMs', '1500'));
    const namedOnly = (get('namedOnly', 'true') ?? 'true') !== 'false';
    const maxCells = Number(get('maxCells', '999999'));
    const [south, west, north, east] = bbox.split(',').map((v) => Number(v.trim()));
    if ([south, west, north, east].some((v) => Number.isNaN(v))) {
        throw new HttpError(400, 'Invalid --bbox. Expected "south,west,north,east"');
    }
    if (!Number.isFinite(step) || step <= 0)
        throw new HttpError(400, 'Invalid --step');
    return { south, west, north, east, step, delayMs, namedOnly, maxCells };
}
function toOsmType(type) {
    switch (type) {
        case 'node':
            return 'NODE';
        case 'way':
            return 'WAY';
        case 'relation':
            return 'RELATION';
    }
}
function elementCenter(el) {
    if (el.type === 'node' && el.lat != null && el.lon != null) {
        return { lat: el.lat, lng: el.lon };
    }
    if (el.center?.lat != null && el.center?.lon != null) {
        return { lat: el.center.lat, lng: el.center.lon };
    }
    return null;
}
async function fetchOverpass(bbox) {
    const waterRegex = '^(lake|pond|reservoir)$';
    const query = `
[out:json][timeout:180];
(
  node["natural"="water"]["water"~"${waterRegex}"](${bbox.s},${bbox.w},${bbox.n},${bbox.e});
  way["natural"="water"]["water"~"${waterRegex}"](${bbox.s},${bbox.w},${bbox.n},${bbox.e});
  relation["natural"="water"]["water"~"${waterRegex}"](${bbox.s},${bbox.w},${bbox.n},${bbox.e});
);
out center tags;
`;
    const res = await fetch('https://overpass-api.de/api/interpreter', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded;charset=UTF-8' },
        body: new URLSearchParams({ data: query }).toString(),
    });
    if (!res.ok) {
        const text = await res.text().catch(() => '');
        throw new HttpError(res.status, `Overpass error ${res.status}`, text.slice(0, 400));
    }
    return (await res.json());
}
async function upsertElements(elements, namedOnly) {
    let insertedOrUpdated = 0;
    for (const el of elements) {
        const center = elementCenter(el);
        if (!center)
            continue;
        const tags = el.tags ?? {};
        const name = tags.name?.trim() || null;
        if (namedOnly && !name)
            continue;
        const waterType = tags.water?.trim() || null;
        const osmType = toOsmType(el.type);
        const osmId = String(el.id);
        await prisma.waterBody.upsert({
            where: { osmType_osmId: { osmType, osmId } },
            update: {
                name,
                waterType,
                lat: center.lat,
                lng: center.lng,
            },
            create: {
                osmType,
                osmId,
                name,
                waterType,
                lat: center.lat,
                lng: center.lng,
            },
        });
        insertedOrUpdated += 1;
    }
    return insertedOrUpdated;
}
async function main() {
    const { south, west, north, east, step, delayMs, namedOnly, maxCells } = parseArgs();
    let total = 0;
    let cells = 0;
    for (let lat = south; lat < north; lat += step) {
        for (let lng = west; lng < east; lng += step) {
            if (cells >= maxCells)
                break;
            const bbox = {
                s: lat,
                w: lng,
                n: Math.min(lat + step, north),
                e: Math.min(lng + step, east),
            };
            // eslint-disable-next-line no-console
            console.log(`Overpass bbox ${bbox.s.toFixed(2)},${bbox.w.toFixed(2)},${bbox.n.toFixed(2)},${bbox.e.toFixed(2)}...`);
            let attempt = 0;
            // Retry a few times with backoff.
            while (true) {
                try {
                    const data = await fetchOverpass(bbox);
                    const count = await upsertElements(data.elements, namedOnly);
                    total += count;
                    // eslint-disable-next-line no-console
                    console.log(`  upserted: ${count} (total: ${total})`);
                    break;
                }
                catch (e) {
                    attempt += 1;
                    if (attempt >= 4)
                        throw e;
                    const backoff = delayMs * attempt;
                    // eslint-disable-next-line no-console
                    console.warn(`  retry ${attempt} in ${backoff}ms`);
                    await sleep(backoff);
                }
            }
            cells += 1;
            await sleep(delayMs);
        }
        if (cells >= maxCells)
            break;
    }
    // eslint-disable-next-line no-console
    console.log(`Done. Upserted ${total} water bodies.`);
}
main()
    .then(async () => prisma.$disconnect())
    .catch(async (e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
});
