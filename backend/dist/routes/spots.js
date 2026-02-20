import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { requireAuth } from '../middleware/requireAuth.js';
export const spotsRouter = Router();
spotsRouter.get('/', async (_req, res) => {
    const spots = await prisma.fishingSpot.findMany({
        orderBy: { createdAt: 'asc' },
        select: { id: true, name: true, lat: true, lng: true, region: true },
    });
    res.json(spots);
});
spotsRouter.get('/:id', async (req, res) => {
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const spot = await prisma.fishingSpot.findUnique({
        where: { id },
        select: { id: true, name: true, lat: true, lng: true, region: true },
    });
    if (!spot)
        return res.status(404).json({ error: 'Spot not found' });
    const since2d = new Date(Date.now() - 1000 * 60 * 60 * 24 * 2);
    const posts = await prisma.feedPost.findMany({
        where: { spotId: id, createdAt: { gte: since2d } },
        orderBy: { createdAt: 'desc' },
        take: 30,
        select: {
            id: true,
            fish: true,
            photoUrl: true,
            lengthCm: true,
            weightKg: true,
            createdAt: true,
            user: { select: { username: true } },
            _count: { select: { likes: true } },
        },
    });
    const since30d = new Date(Date.now() - 1000 * 60 * 60 * 24 * 30);
    const catches = await prisma.catchEntry.findMany({
        where: { spotId: id, countedForStats: true, createdAt: { gte: since30d } },
        select: { fish: true, baitType: true },
    });
    const fishCounts = new Map();
    const baitCounts = new Map();
    for (const c of catches) {
        fishCounts.set(c.fish, (fishCounts.get(c.fish) ?? 0) + 1);
        if (c.baitType)
            baitCounts.set(c.baitType, (baitCounts.get(c.baitType) ?? 0) + 1);
    }
    const topFish = [...fishCounts.entries()]
        .sort((a, b) => b[1] - a[1])
        .slice(0, 8)
        .map(([name, count]) => ({ name, count }));
    const topBaits = [...baitCounts.entries()]
        .sort((a, b) => b[1] - a[1])
        .slice(0, 8)
        .map(([name, count]) => ({ name, count }));
    res.json({
        spot,
        stats: { topFish, topBaits },
        recentPosts: posts.map((p) => ({
            id: p.id,
            fish: p.fish,
            photoUrl: p.photoUrl,
            lengthCm: p.lengthCm,
            weightKg: p.weightKg,
            likes: p._count.likes,
            username: p.user.username,
            createdAt: p.createdAt,
        })),
    });
});
spotsRouter.post('/', requireAuth, async (req, res) => {
    const body = z
        .object({
        name: z.string().min(3).max(80),
        lat: z.number().min(-90).max(90),
        lng: z.number().min(-180).max(180),
        region: z.string().min(2).max(60).optional(),
    })
        .parse(req.body);
    const spot = await prisma.fishingSpot.create({
        data: body,
        select: { id: true, name: true, lat: true, lng: true, region: true },
    });
    res.status(201).json(spot);
});
