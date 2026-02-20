import { prisma } from '../prisma.js';
export function normalizeNameKeySearch(value) {
    return value
        .trim()
        .replace(/\s+/g, ' ')
        .toLowerCase()
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '');
}
let backfilled = false;
export async function ensureNameKeySearchBackfill() {
    if (backfilled)
        return;
    backfilled = true;
    // Fishing spots
    for (;;) {
        const batch = await prisma.fishingSpot.findMany({
            where: { OR: [{ nameKeySearch: null }, { nameKeySearch: '' }] },
            take: 500,
            select: { id: true, nameKey: true, name: true },
        });
        if (batch.length === 0)
            break;
        await prisma.$transaction(batch.map((row) => prisma.fishingSpot.update({
            where: { id: row.id },
            data: { nameKeySearch: normalizeNameKeySearch(row.nameKey || row.name) },
        })));
    }
    // Saved waters
    for (;;) {
        const batch = await prisma.savedWater.findMany({
            where: { OR: [{ nameKeySearch: null }, { nameKeySearch: '' }] },
            take: 500,
            select: { id: true, nameKey: true, name: true },
        });
        if (batch.length === 0)
            break;
        await prisma.$transaction(batch.map((row) => prisma.savedWater.update({
            where: { id: row.id },
            data: { nameKeySearch: normalizeNameKeySearch(row.nameKey || row.name) },
        })));
    }
}
