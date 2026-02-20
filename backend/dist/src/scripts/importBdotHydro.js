import 'dotenv/config';
import fs from 'node:fs/promises';
import path from 'node:path';
import { HydroFeatureType, HydroGeometryKind, HydroSource, } from '@prisma/client';
import { prisma } from '../prisma.js';
import { HttpError } from '../utils/httpError.js';
function parseArgs() {
    const args = process.argv.slice(2);
    const get = (key, fallback) => {
        const idx = args.indexOf(`--${key}`);
        if (idx === -1)
            return fallback;
        return args[idx + 1] ?? fallback;
    };
    const file = get('file');
    if (!file)
        throw new HttpError(400, 'Missing --file <path-to-geojson>');
    const source = (get('source', 'BDOT10K') ?? 'BDOT10K').toUpperCase();
    const featureType = (get('featureType', 'OTHER') ?? 'OTHER').toUpperCase();
    const idProp = (get('idProp', 'id,ID,gml_id,GML_ID,IDENTYFIKATOR') ?? '')
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);
    const nameProp = (get('nameProp', 'name,NAME,nazwa,NAZWA') ?? '')
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);
    const lowEpsilon = Number(get('lowEpsilon', '0.002')); // ~200m
    const highEpsilon = Number(get('highEpsilon', '0.0004')); // ~40m
    const maxFeatures = Number(get('maxFeatures', '999999'));
    const segmentKm = Number(get('segmentKm', '0'));
    const parsedSource = source === 'OSM'
        ? HydroSource.OSM
        : source === 'BDOT10K'
            ? HydroSource.BDOT10K
            : null;
    if (!parsedSource)
        throw new HttpError(400, `Invalid --source: ${source}`);
    const parsedType = (() => {
        switch (featureType) {
            case 'LAKE':
                return HydroFeatureType.LAKE;
            case 'POND':
                return HydroFeatureType.POND;
            case 'RESERVOIR':
                return HydroFeatureType.RESERVOIR;
            case 'RIVER':
                return HydroFeatureType.RIVER;
            case 'STREAM':
                return HydroFeatureType.STREAM;
            case 'CANAL':
                return HydroFeatureType.CANAL;
            case 'OTHER':
                return HydroFeatureType.OTHER;
            default:
                throw new HttpError(400, `Invalid --featureType: ${featureType}`);
        }
    })();
    if (!Number.isFinite(lowEpsilon) || lowEpsilon < 0) {
        throw new HttpError(400, 'Invalid --lowEpsilon');
    }
    if (!Number.isFinite(highEpsilon) || highEpsilon < 0) {
        throw new HttpError(400, 'Invalid --highEpsilon');
    }
    if (!Number.isFinite(maxFeatures) || maxFeatures <= 0) {
        throw new HttpError(400, 'Invalid --maxFeatures');
    }
    if (!Number.isFinite(segmentKm) || segmentKm < 0) {
        throw new HttpError(400, 'Invalid --segmentKm');
    }
    return {
        file: path.resolve(file),
        source: parsedSource,
        featureType: parsedType,
        idProp,
        nameProp,
        lowEpsilon,
        highEpsilon,
        maxFeatures,
        segmentKm,
    };
}
function asNumber(v) {
    if (typeof v === 'number' && Number.isFinite(v))
        return v;
    if (typeof v === 'string' && v.trim() !== '') {
        const n = Number(v);
        if (Number.isFinite(n))
            return n;
    }
    return null;
}
function getPropString(props, keys) {
    if (!props)
        return null;
    for (const key of keys) {
        const v = props[key];
        if (typeof v === 'string' && v.trim())
            return v.trim();
        if (typeof v === 'number' && Number.isFinite(v))
            return String(v);
    }
    return null;
}
function samePoint(a, b) {
    return a.length >= 2 && b.length >= 2 && a[0] === b[0] && a[1] === b[1];
}
function closeRing(ring) {
    if (ring.length < 2)
        return ring;
    if (!samePoint(ring[0], ring[ring.length - 1])) {
        return [...ring, ring[0]];
    }
    return ring;
}
function pointDistanceToSegment(p, a, b) {
    const px = p[0];
    const py = p[1];
    const ax = a[0];
    const ay = a[1];
    const bx = b[0];
    const by = b[1];
    const dx = bx - ax;
    const dy = by - ay;
    if (dx === 0 && dy === 0) {
        const ux = px - ax;
        const uy = py - ay;
        return Math.hypot(ux, uy);
    }
    const t = ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy);
    const tt = Math.max(0, Math.min(1, t));
    const cx = ax + tt * dx;
    const cy = ay + tt * dy;
    return Math.hypot(px - cx, py - cy);
}
function rdp(points, epsilon) {
    if (points.length <= 2)
        return points;
    let dmax = 0;
    let index = 0;
    const start = points[0];
    const end = points[points.length - 1];
    for (let i = 1; i < points.length - 1; i += 1) {
        const d = pointDistanceToSegment(points[i], start, end);
        if (d > dmax) {
            index = i;
            dmax = d;
        }
    }
    if (dmax > epsilon) {
        const left = rdp(points.slice(0, index + 1), epsilon);
        const right = rdp(points.slice(index), epsilon);
        return [...left.slice(0, -1), ...right];
    }
    return [start, end];
}
function simplifyLine(points, epsilon) {
    if (epsilon <= 0)
        return points;
    const filtered = points
        .map((p) => (Array.isArray(p) && p.length >= 2 ? [asNumber(p[0]), asNumber(p[1])] : null))
        .filter((p) => !!p && p[0] != null && p[1] != null)
        .map((p) => [p[0], p[1]]);
    if (filtered.length <= 2)
        return filtered;
    return rdp(filtered, epsilon);
}
function simplifyPolygonRings(rings, epsilon) {
    return rings
        .map((ring) => closeRing(simplifyLine(ring, epsilon)))
        .filter((ring) => ring.length >= 4);
}
function bboxFromCoordsIterator(coords) {
    let minLng = Number.POSITIVE_INFINITY;
    let minLat = Number.POSITIVE_INFINITY;
    let maxLng = Number.NEGATIVE_INFINITY;
    let maxLat = Number.NEGATIVE_INFINITY;
    for (const c of coords) {
        const lng = c[0];
        const lat = c[1];
        if (!Number.isFinite(lng) || !Number.isFinite(lat))
            continue;
        if (lng < minLng)
            minLng = lng;
        if (lat < minLat)
            minLat = lat;
        if (lng > maxLng)
            maxLng = lng;
        if (lat > maxLat)
            maxLat = lat;
    }
    if (![minLng, minLat, maxLng, maxLat].every((v) => Number.isFinite(v))) {
        return null;
    }
    return { minLng, minLat, maxLng, maxLat };
}
function* iterateGeometryCoords(geometry) {
    switch (geometry.type) {
        case 'LineString':
            for (const p of geometry.coordinates)
                yield p;
            return;
        case 'MultiLineString':
            for (const line of geometry.coordinates)
                for (const p of line)
                    yield p;
            return;
        case 'Polygon':
            for (const ring of geometry.coordinates)
                for (const p of ring)
                    yield p;
            return;
        case 'MultiPolygon':
            for (const poly of geometry.coordinates)
                for (const ring of poly)
                    for (const p of ring)
                        yield p;
            return;
    }
}
function normalizeGeometryKind(geometry) {
    if (geometry.type === 'LineString' || geometry.type === 'MultiLineString')
        return HydroGeometryKind.POLYLINE;
    return HydroGeometryKind.POLYGON;
}
function simplifyGeometry(geometry, epsilon) {
    if (epsilon <= 0)
        return geometry;
    switch (geometry.type) {
        case 'LineString':
            return { type: 'LineString', coordinates: simplifyLine(geometry.coordinates, epsilon) };
        case 'MultiLineString':
            return {
                type: 'MultiLineString',
                coordinates: geometry.coordinates
                    .map((line) => simplifyLine(line, epsilon))
                    .filter((line) => line.length >= 2),
            };
        case 'Polygon':
            return { type: 'Polygon', coordinates: simplifyPolygonRings(geometry.coordinates, epsilon) };
        case 'MultiPolygon':
            return {
                type: 'MultiPolygon',
                coordinates: geometry.coordinates
                    .map((poly) => simplifyPolygonRings(poly, epsilon))
                    .filter((poly) => poly.length > 0),
            };
    }
}
function haversineMeters(a, b) {
    const toRad = (deg) => (deg * Math.PI) / 180;
    const [lng1, lat1] = a;
    const [lng2, lat2] = b;
    const dLat = toRad(lat2 - lat1);
    const dLng = toRad(lng2 - lng1);
    const r = 6371000;
    const h = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) * Math.sin(dLng / 2);
    return 2 * r * Math.asin(Math.sqrt(h));
}
function interpolatePoint(a, b, t) {
    return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
}
function splitLineString(points, segmentMeters) {
    if (segmentMeters <= 0 || points.length < 2)
        return [points];
    const segments = [];
    let current = [points[0]];
    let dist = 0;
    let prev = points[0];
    for (let i = 1; i < points.length; i += 1) {
        const next = points[i];
        let segDist = haversineMeters(prev, next);
        if (segDist <= 0)
            continue;
        while (dist + segDist >= segmentMeters) {
            const remain = segmentMeters - dist;
            const t = remain / segDist;
            const split = interpolatePoint(prev, next, t);
            current.push(split);
            if (current.length >= 2)
                segments.push(current);
            current = [split];
            prev = split;
            segDist = haversineMeters(prev, next);
            dist = 0;
            if (segDist <= 0)
                break;
        }
        current.push(next);
        dist += segDist;
        prev = next;
    }
    if (current.length >= 2)
        segments.push(current);
    return segments;
}
function splitGeometryByDistance(geometry, segmentMeters) {
    if (segmentMeters <= 0)
        return [geometry];
    if (geometry.type === 'LineString') {
        return splitLineString(geometry.coordinates, segmentMeters).map((coords) => ({
            type: 'LineString',
            coordinates: coords,
        }));
    }
    if (geometry.type === 'MultiLineString') {
        const out = [];
        geometry.coordinates.forEach((line) => {
            const segments = splitLineString(line, segmentMeters);
            for (const coords of segments) {
                out.push({ type: 'LineString', coordinates: coords });
            }
        });
        return out;
    }
    return [geometry];
}
async function main() {
    const { file, source, featureType, idProp, nameProp, lowEpsilon, highEpsilon, maxFeatures, segmentKm, } = parseArgs();
    const raw = await fs.readFile(file, 'utf8');
    const json = JSON.parse(raw);
    if (json?.type !== 'FeatureCollection' || !Array.isArray(json.features)) {
        throw new HttpError(400, 'Expected GeoJSON FeatureCollection');
    }
    let upserted = 0;
    let skipped = 0;
    for (let i = 0; i < json.features.length && upserted + skipped < maxFeatures; i += 1) {
        const f = json.features[i];
        if (!f || f.type !== 'Feature' || !f.geometry) {
            skipped += 1;
            continue;
        }
        const props = f.properties ?? null;
        const externalId = (typeof f.id === 'string' || typeof f.id === 'number' ? String(f.id) : null) ??
            getPropString(props, idProp) ??
            `idx_${i}`;
        const name = getPropString(props, nameProp);
        const geometry = f.geometry;
        const geometryKind = normalizeGeometryKind(geometry);
        const segmentMeters = segmentKm * 1000;
        const parts = geometryKind === HydroGeometryKind.POLYLINE
            ? splitGeometryByDistance(geometry, segmentMeters)
            : [geometry];
        for (let p = 0; p < parts.length; p += 1) {
            const part = parts[p];
            const partExternalId = parts.length > 1 ? `${externalId}_seg${p + 1}` : externalId;
            const bbox = bboxFromCoordsIterator(iterateGeometryCoords(part));
            if (!bbox) {
                skipped += 1;
                continue;
            }
            const centroidLat = (bbox.minLat + bbox.maxLat) / 2;
            const centroidLng = (bbox.minLng + bbox.maxLng) / 2;
            const geomHigh = simplifyGeometry(part, highEpsilon);
            const geomLow = simplifyGeometry(part, lowEpsilon);
            await prisma.hydroFeature.upsert({
                where: { source_externalId: { source, externalId: partExternalId } },
                update: {
                    name,
                    featureType,
                    geometryKind,
                    bboxMinLat: bbox.minLat,
                    bboxMinLng: bbox.minLng,
                    bboxMaxLat: bbox.maxLat,
                    bboxMaxLng: bbox.maxLng,
                    centroidLat,
                    centroidLng,
                    geom: geomHigh,
                    geomLow: geomLow,
                },
                create: {
                    source,
                    externalId: partExternalId,
                    name,
                    featureType,
                    geometryKind,
                    bboxMinLat: bbox.minLat,
                    bboxMinLng: bbox.minLng,
                    bboxMaxLat: bbox.maxLat,
                    bboxMaxLng: bbox.maxLng,
                    centroidLat,
                    centroidLng,
                    geom: geomHigh,
                    geomLow: geomLow,
                },
            });
            upserted += 1;
            if (upserted % 500 === 0) {
                // eslint-disable-next-line no-console
                console.log(`Upserted ${upserted}...`);
            }
        }
    }
    // eslint-disable-next-line no-console
    console.log(`Done. Upserted ${upserted}. Skipped ${skipped}.`);
}
main()
    .then(async () => prisma.$disconnect())
    .catch(async (e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
});
