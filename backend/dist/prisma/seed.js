import 'dotenv/config';
import { PrismaClient, FishingMethod, OsmElementType } from '@prisma/client';
import bcrypt from 'bcryptjs';
const prisma = new PrismaClient();
function normalizeNameKey(name) {
    return name.trim().replace(/\s+/g, ' ').toLowerCase();
}
async function main() {
    const passwordHash = await bcrypt.hash('password123', 10);
    const user = await prisma.user.upsert({
        where: { email: 'demo@fishtrack.app' },
        update: {
            passwordHash,
            username: 'Wędkarz#120',
            trustLevel: 'TRUSTED',
        },
        create: {
            email: 'demo@fishtrack.app',
            username: 'Wędkarz#120',
            passwordHash,
            xp: 0,
            trustLevel: 'TRUSTED',
        },
        select: { id: true },
    });
    await prisma.fishingSpot.createMany({
        data: [
            {
                ownerId: user.id,
                name: 'Wisła – Warszawa',
                nameKey: normalizeNameKey('Wisła – Warszawa'),
                lat: 52.2297,
                lng: 21.0122,
                region: 'Mazowieckie',
            },
            {
                ownerId: user.id,
                name: 'Jezioro Zegrzyńskie',
                nameKey: normalizeNameKey('Jezioro Zegrzyńskie'),
                lat: 52.4379,
                lng: 21.0633,
                region: 'Mazowieckie',
            },
            {
                ownerId: user.id,
                name: 'Odra – Wrocław',
                nameKey: normalizeNameKey('Odra – Wrocław'),
                lat: 51.1079,
                lng: 17.0385,
                region: 'Dolnośląskie',
            },
        ],
        skipDuplicates: true,
    });
    await prisma.waterBody.createMany({
        data: [
            {
                osmType: OsmElementType.RELATION,
                osmId: '123456',
                name: 'Jezioro Zegrzyńskie',
                waterType: 'reservoir',
                lat: 52.4379,
                lng: 21.0633,
            },
            {
                osmType: OsmElementType.WAY,
                osmId: '654321',
                name: 'Staw (demo)',
                waterType: 'pond',
                lat: 52.2297,
                lng: 21.0322,
            },
        ],
        skipDuplicates: true,
    });
    const demo = await prisma.user.findUnique({ where: { email: 'demo@fishtrack.app' } });
    const spot = await prisma.fishingSpot.findFirst({ where: { name: 'Wisła – Warszawa' } });
    if (demo && spot) {
        const session = await prisma.fishingSession.create({
            data: {
                userId: demo.id,
                spotId: spot.id,
                method: FishingMethod.SPINNING,
                startedAt: new Date(Date.now() - 1000 * 60 * 60 * 2),
                endedAt: new Date(Date.now() - 1000 * 60 * 60),
                shared: true,
            },
        });
        const catchEntry = await prisma.catchEntry.create({
            data: {
                userId: demo.id,
                sessionId: session.id,
                spotId: spot.id,
                method: FishingMethod.SPINNING,
                fish: 'Szczupak',
                lengthCm: 72,
                weightKg: 3.4,
                photoUrl: 'https://picsum.photos/seed/fish_seed_1/800/1000',
                baitType: 'Wobler',
                baitColor: 'Naturalny',
                countedForStats: true,
            },
        });
        await prisma.feedPost.create({
            data: {
                userId: demo.id,
                spotId: spot.id,
                catchId: catchEntry.id,
                fish: catchEntry.fish,
                photoUrl: catchEntry.photoUrl,
                lengthCm: catchEntry.lengthCm,
                weightKg: catchEntry.weightKg,
            },
        });
    }
}
main()
    .then(async () => prisma.$disconnect())
    .catch(async (e) => {
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
});
