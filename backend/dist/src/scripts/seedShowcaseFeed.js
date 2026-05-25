import 'dotenv/config';
import bcrypt from 'bcryptjs';
import { PrismaClient } from '@prisma/client';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const prisma = new PrismaClient();
const TUNNEL_BASE_URL = 'https://organised-array-lit-handle.trycloudflare.com';
const showcaseItems = [
    {
        key: 'jesiotr',
        fish: 'Jesiotr',
        imageFile: 'jesiotr.png',
        likeCount: 9042,
        userEmail: 'bartek@fishtrack.app',
        userName: 'Bartek',
        spotName: 'Jezioro Zegrzyńskie',
        spotNameKey: 'jezioro zegrzyńskie',
        lat: 52.4379,
        lng: 21.0633,
        region: 'Mazowieckie',
        createdAt: new Date(Date.now() - 0 * 60 * 1000),
    },
    {
        key: 'okon-1',
        fish: 'Okoń',
        imageFile: 'okon.jpg',
        likeCount: 6371,
        userEmail: 'oliwier@fishtrack.app',
        userName: 'Oliwier',
        spotName: 'Wisła – Warszawa',
        spotNameKey: 'wisła – warszawa',
        lat: 52.2297,
        lng: 21.0122,
        region: 'Mazowieckie',
        createdAt: new Date(Date.now() - 1 * 60 * 1000),
    },
    {
        key: 'szczupak',
        fish: 'Szczupak',
        imageFile: 'szczupak.jpg',
        likeCount: 2845,
        userEmail: 'konto2@fishtrack.app',
        userName: 'Konto2',
        spotName: 'Zalew Domaniowski',
        spotNameKey: 'zalew domaniowski',
        lat: 51.3812,
        lng: 20.9926,
        region: 'Mazowieckie',
        createdAt: new Date(Date.now() - 2 * 60 * 1000),
    },
    {
        key: 'okon-2',
        fish: 'Okoń',
        imageFile: 'okon2.jpg',
        likeCount: 712,
        userEmail: 'marcel@fishtrack.app',
        userName: 'Marcel',
        spotName: 'Jezioro Zdworskie',
        spotNameKey: 'jezioro zdworskie',
        lat: 52.4449,
        lng: 19.6084,
        region: 'Mazowieckie',
        createdAt: new Date(Date.now() - 3 * 60 * 1000),
    },
];
function rootDir() {
    return path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');
}
function normalizeNameKey(name) {
    return name.trim().replace(/\s+/g, ' ').toLowerCase();
}
async function ensureFiles() {
    const root = rootDir();
    const uploadsDir = path.join(root, 'backend', 'uploads', 'catches');
    await fs.mkdir(uploadsDir, { recursive: true });
    for (const item of showcaseItems) {
        const src = path.join(root, item.imageFile);
        const ext = path.extname(item.imageFile) || '.jpg';
        const dest = path.join(uploadsDir, `showcase_${item.key}${ext}`);
        await fs.copyFile(src, dest);
    }
}
async function ensureDemoUser(email, username) {
    const passwordHash = await bcrypt.hash('1234', 10);
    return prisma.user.upsert({
        where: { email },
        update: {
            username,
            passwordHash,
        },
        create: {
            email,
            username,
            passwordHash,
            xp: 0,
            trustLevel: 'NEW',
        },
        select: { id: true, email: true, username: true },
    });
}
async function ensureSpot(userId, item) {
    return prisma.fishingSpot.upsert({
        where: {
            ownerId_nameKey: {
                ownerId: userId,
                nameKey: normalizeNameKey(item.spotName),
            },
        },
        update: {
            name: item.spotName,
            lat: item.lat,
            lng: item.lng,
            region: item.region,
            hydroFeatureId: null,
        },
        create: {
            ownerId: userId,
            name: item.spotName,
            nameKey: normalizeNameKey(item.spotName),
            lat: item.lat,
            lng: item.lng,
            region: item.region,
            hydroFeatureId: null,
        },
        select: { id: true },
    });
}
async function ensureLikePool(count) {
    const passwordHash = await bcrypt.hash('1234', 10);
    const batches = [];
    let batch = [];
    for (let i = 1; i <= count; i++) {
        const id = `showcase_like_user_${String(i).padStart(5, '0')}`;
        batch.push({
            id,
            email: `showcase.like.${String(i).padStart(5, '0')}@fishtrack.app`,
            username: `Like${String(i).padStart(5, '0')}`,
            passwordHash,
            xp: 0,
            trustLevel: 'NEW',
        });
        if (batch.length >= 500) {
            batches.push(batch);
            batch = [];
        }
    }
    if (batch.length > 0)
        batches.push(batch);
    for (const chunk of batches) {
        await prisma.user.createMany({
            data: chunk,
            skipDuplicates: true,
        });
    }
    return Array.from({ length: count }, (_, i) => `showcase_like_user_${String(i + 1).padStart(5, '0')}`);
}
async function main() {
    await ensureFiles();
    const users = new Map();
    const spots = new Map();
    for (const item of showcaseItems) {
        const user = await ensureDemoUser(item.userEmail, item.userName);
        users.set(item.userEmail, user);
        const spot = await ensureSpot(user.id, item);
        spots.set(`${item.userEmail}:${item.spotNameKey}`, spot);
    }
    const maxLikes = Math.max(...showcaseItems.map((item) => item.likeCount));
    const likeUserIds = await ensureLikePool(maxLikes);
    for (const item of showcaseItems) {
        const user = users.get(item.userEmail);
        const spot = spots.get(`${item.userEmail}:${item.spotNameKey}`);
        if (!user || !spot)
            continue;
        const photoUrl = `${TUNNEL_BASE_URL}/uploads/catches/showcase_${item.key}${path.extname(item.imageFile) || '.jpg'}`;
        const postId = `showcase_post_${item.key}`;
        await prisma.feedPost.upsert({
            where: { id: postId },
            update: {
                userId: user.id,
                spotId: spot.id,
                fish: item.fish,
                photoUrl,
                createdAt: item.createdAt,
            },
            create: {
                id: postId,
                userId: user.id,
                spotId: spot.id,
                fish: item.fish,
                photoUrl,
                createdAt: item.createdAt,
            },
        });
        const likesData = likeUserIds.slice(0, item.likeCount).map((userId, index) => ({
            id: `showcase_like_${item.key}_${String(index + 1).padStart(5, '0')}`,
            userId,
            postId,
            xpGranted: false,
        }));
        for (let i = 0; i < likesData.length; i += 500) {
            await prisma.like.createMany({
                data: likesData.slice(i, i + 500),
                skipDuplicates: true,
            });
        }
    }
    // Keep the freshest showcase posts first.
    const posts = await prisma.feedPost.findMany({
        where: {
            id: { in: showcaseItems.map((item) => `showcase_post_${item.key}`) },
        },
        orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
        select: { id: true, createdAt: true, fish: true },
    });
    // eslint-disable-next-line no-console
    console.log(`Seeded showcase feed posts: ${posts.map((p) => `${p.fish} (${p.id})`).join(', ')}`);
}
main()
    .then(async () => {
    await prisma.$disconnect();
})
    .catch(async (error) => {
    console.error(error);
    await prisma.$disconnect();
    process.exit(1);
});
