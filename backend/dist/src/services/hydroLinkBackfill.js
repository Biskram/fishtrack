import { prisma } from '../prisma.js';
let backfilled = false;
export async function ensureHydroLinkBackfill() {
    if (backfilled)
        return;
    backfilled = true;
    for (;;) {
        const batch = await prisma.fishingSpot.findMany({
            where: {
                hydroFeatureId: null,
                isPrivate: false,
                name: { not: '' },
            },
            take: 250,
            select: { id: true, name: true, lat: true, lng: true },
        });
        if (batch.length === 0)
            break;
        const updates = [];
        for (const spot of batch) {
            const features = await prisma.hydroFeature.findMany({
                where: { name: { equals: spot.name, mode: 'insensitive' } },
                select: { id: true, centroidLat: true, centroidLng: true },
            });
            if (features.length === 0)
                continue;
            const nearest = features.reduce((best, current) => {
                const dLat = current.centroidLat - spot.lat;
                const dLng = current.centroidLng - spot.lng;
                const distSq = dLat * dLat + dLng * dLng;
                if (!best)
                    return { feature: current, distSq };
                if (distSq < best.distSq)
                    return { feature: current, distSq };
                return best;
            }, null);
            if (!nearest)
                continue;
            updates.push(prisma.fishingSpot.update({
                where: { id: spot.id },
                data: { hydroFeatureId: nearest.feature.id },
            }));
        }
        if (updates.length === 0)
            break;
        await prisma.$transaction(updates);
    }
}
