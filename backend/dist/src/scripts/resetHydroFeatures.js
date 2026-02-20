import 'dotenv/config';
import { HydroSource } from '@prisma/client';
import { prisma } from '../prisma.js';
function parseArgs() {
    const args = process.argv.slice(2);
    const get = (key, fallback) => {
        const idx = args.indexOf(`--${key}`);
        if (idx === -1)
            return fallback;
        return args[idx + 1] ?? fallback;
    };
    const source = (get('source', 'BDOT10K') ?? 'BDOT10K').toUpperCase();
    const parsed = source === 'OSM' ? HydroSource.OSM : source === 'BDOT10K' ? HydroSource.BDOT10K : null;
    if (!parsed)
        throw new Error(`Invalid --source: ${source}`);
    return { source: parsed };
}
async function main() {
    const { source } = parseArgs();
    const ids = await prisma.hydroFeature.findMany({
        where: { source },
        select: { id: true },
    });
    const hydroIds = ids.map((r) => r.id);
    if (hydroIds.length === 0) {
        // eslint-disable-next-line no-console
        console.log('No hydro features to delete.');
        return;
    }
    await prisma.fishingSpot.updateMany({
        where: { hydroFeatureId: { in: hydroIds } },
        data: { hydroFeatureId: null },
    });
    const deleted = await prisma.hydroFeature.deleteMany({
        where: { source },
    });
    // eslint-disable-next-line no-console
    console.log(`Cleared hydro features for ${source}. Deleted: ${deleted.count}`);
}
main()
    .then(async () => prisma.$disconnect())
    .catch(async (e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
});
