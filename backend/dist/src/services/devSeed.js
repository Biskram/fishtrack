import bcrypt from 'bcryptjs';
import { prisma } from '../prisma.js';
import { env } from '../config.js';
export async function ensureDevSeed() {
    if (env.NODE_ENV !== 'development')
        return;
    if ((process.env.AUTO_SEED ?? 'true') === 'false')
        return;
    const passwordHash = await bcrypt.hash('1234', 10);
    const demoUsers = [
        { email: 'oliwier@fishtrack.app', username: 'Oliwier', trustLevel: 'TRUSTED' },
        { email: 'marcel@fishtrack.app', username: 'Marcel', trustLevel: 'NEW' },
        { email: 'bartek@fishtrack.app', username: 'Bartek', trustLevel: 'VERIFIED' },
        { email: 'konto1@fishtrack.app', username: 'Konto1', trustLevel: 'NEW' },
        { email: 'konto2@fishtrack.app', username: 'Konto2', trustLevel: 'TRUSTED' },
        { email: 'konto3@fishtrack.app', username: 'Konto3', trustLevel: 'NEW' },
    ];
    const seedSpots = [
        { nameKey: 'wisła – warszawa', name: 'Wisła – Warszawa', lat: 52.2297, lng: 21.0122, region: 'Mazowieckie' },
        { nameKey: 'jezioro zegrzyńskie', name: 'Jezioro Zegrzyńskie', lat: 52.4379, lng: 21.0633, region: 'Mazowieckie' },
        { nameKey: 'zalew domaniowski', name: 'Zalew Domaniowski', lat: 51.3812, lng: 20.9926, region: 'Mazowieckie' },
        { nameKey: 'jezioro zdworskie', name: 'Jezioro Zdworskie', lat: 52.4449, lng: 19.6084, region: 'Mazowieckie' },
    ];
    for (const u of demoUsers) {
        const user = await prisma.user.upsert({
            where: { email: u.email },
            update: { passwordHash, username: u.username },
            create: {
                email: u.email,
                username: u.username,
                passwordHash,
                xp: 0,
                trustLevel: u.trustLevel,
            },
            select: { id: true },
        });
        await prisma.fishingSpot.createMany({
            data: seedSpots.map((s) => ({ ownerId: user.id, ...s })),
            skipDuplicates: true,
        });
        // Save 2 default waters per user (maxSavedPerUser in config is 2 for MVP).
        const toSave = seedSpots.slice(0, 2);
        for (const w of toSave) {
            const spot = await prisma.fishingSpot.findUnique({
                where: { ownerId_nameKey: { ownerId: user.id, nameKey: w.nameKey } },
                select: { id: true },
            });
            if (!spot)
                continue;
            await prisma.savedWater.upsert({
                where: { userId_nameKey: { userId: user.id, nameKey: w.nameKey } },
                update: {
                    name: w.name,
                    spotId: spot.id,
                    centroidLat: w.lat,
                    centroidLng: w.lng,
                },
                create: {
                    userId: user.id,
                    name: w.name,
                    nameKey: w.nameKey,
                    spotId: spot.id,
                    centroidLat: w.lat,
                    centroidLng: w.lng,
                },
            });
        }
        // Seed one finished session + one public catch + feed post, only if user has no catches yet.
        const catchesCount = await prisma.catchEntry.count({ where: { userId: user.id } });
        if (catchesCount > 0)
            continue;
        const spot = await prisma.fishingSpot.findFirst({
            where: { ownerId: user.id },
            orderBy: { createdAt: 'asc' },
            select: { id: true, lat: true, lng: true },
        });
        if (!spot)
            continue;
        const startedAt = new Date(Date.now() - 1000 * 60 * 60 * 5);
        const endedAt = new Date(Date.now() - 1000 * 60 * 60 * 3);
        const session = await prisma.fishingSession.create({
            data: {
                userId: user.id,
                spotId: spot.id,
                method: null,
                startedAt,
                endedAt,
                shared: true,
            },
            select: { id: true },
        });
        const fish = ['Okoń', 'Szczupak', 'Karp', 'Sandacz', 'Leszcz'][Math.floor(Math.random() * 5)];
        const photoUrl = `https://picsum.photos/seed/fishtrack_${encodeURIComponent(u.email)}/900/1200`;
        const createdCatch = await prisma.catchEntry.create({
            data: {
                userId: user.id,
                sessionId: session.id,
                spotId: spot.id,
                method: 'SPINNING',
                fish,
                photoUrl,
                photoSource: 'CAMERA',
                sharedPublic: true,
                publishStatus: 'PUBLISHED',
                publishMessage: 'Opublikowano.',
                shareXpGranted: true,
                lengthCm: 44,
                weightKg: 1.9,
                baitType: 'Guma',
                baitColor: 'Perła',
                countedForStats: true,
            },
            select: { id: true },
        });
        await prisma.feedPost.create({
            data: {
                userId: user.id,
                spotId: spot.id,
                catchId: createdCatch.id,
                fish,
                photoUrl,
                lengthCm: 44,
                weightKg: 1.9,
            },
            select: { id: true },
        });
    }
}
