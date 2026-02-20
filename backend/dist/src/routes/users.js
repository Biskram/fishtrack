import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { optionalAuth } from '../middleware/optionalAuth.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { appConfig } from '../appConfig.js';
export const usersRouter = Router();
usersRouter.get('/search', optionalAuth, asyncHandler(async (req, res) => {
    const query = z
        .object({
        q: z.string().default(''),
        limit: z.coerce.number().min(1).max(50).default(20),
    })
        .parse(req.query);
    const needle = query.q.trim();
    if (needle.length < 2) {
        return res.json({ items: [] });
    }
    const users = await prisma.user.findMany({
        where: {
            username: {
                contains: needle,
                mode: 'insensitive',
            },
        },
        take: query.limit,
        select: {
            id: true,
            username: true,
            xp: true,
        },
    });
    if (users.length === 0) {
        return res.json({ items: [] });
    }
    const ids = users.map((u) => u.id);
    const myId = req.auth?.userId ?? null;
    const catchesAgg = await prisma.catchEntry.groupBy({
        by: ['userId'],
        where: { userId: { in: ids } },
        _sum: { quantity: true },
    });
    const postsAgg = await prisma.feedPost.groupBy({
        by: ['userId'],
        where: { userId: { in: ids } },
        _count: { _all: true },
    });
    const speciesAgg = await prisma.catchEntry.groupBy({
        by: ['userId', 'fish'],
        where: { userId: { in: ids } },
    });
    const followRows = myId == null
        ? []
        : await prisma.follow.findMany({
            where: { followerId: myId, followingId: { in: ids } },
            select: { followingId: true },
        });
    const followingSet = new Set(followRows.map((r) => r.followingId));
    const postsRaw = await prisma.feedPost.findMany({
        where: { userId: { in: ids } },
        orderBy: [{ likes: { _count: 'desc' } }, { createdAt: 'desc' }],
        take: Math.min(400, query.limit * 12),
        select: {
            id: true,
            userId: true,
            fish: true,
            photoUrl: true,
            createdAt: true,
            spot: { select: { name: true } },
            _count: { select: { likes: true, reports: true } },
        },
    });
    const visiblePosts = postsRaw.filter((p) => p._count.reports < appConfig.feed.reportHideThreshold);
    const topPostsByUser = new Map();
    for (const p of visiblePosts) {
        const arr = topPostsByUser.get(p.userId) ?? [];
        if (arr.length >= 3)
            continue;
        arr.push({
            id: p.id,
            fish: p.fish,
            photoUrl: p.photoUrl,
            likes: p._count.likes,
            spotName: p.spot.name,
        });
        topPostsByUser.set(p.userId, arr);
    }
    const fishCount = new Map(catchesAgg.map((row) => [
        row.userId,
        row._sum.quantity ? Number(row._sum.quantity) : 0,
    ]));
    const postCount = new Map(postsAgg.map((row) => [row.userId, Number(row._count._all ?? 0)]));
    const speciesCount = new Map();
    for (const row of speciesAgg) {
        speciesCount.set(row.userId, (speciesCount.get(row.userId) ?? 0) + 1);
    }
    res.json({
        items: users.map((u) => ({
            id: u.id,
            username: u.username,
            xp: u.xp,
            totalFish: fishCount.get(u.id) ?? 0,
            totalSpecies: speciesCount.get(u.id) ?? 0,
            posts: postCount.get(u.id) ?? 0,
            isFollowing: myId ? followingSet.has(u.id) : false,
            topPosts: topPostsByUser.get(u.id) ?? [],
        })),
    });
}));
usersRouter.get('/:id', optionalAuth, asyncHandler(async (req, res) => {
    const userId = z.string().parse(req.params.id);
    const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { id: true, username: true, xp: true },
    });
    if (!user)
        return res.status(404).json({ error: 'User not found' });
    const totalFishAgg = await prisma.catchEntry.aggregate({
        where: { userId },
        _sum: { quantity: true },
    });
    const totalFish = totalFishAgg._sum.quantity
        ? Number(totalFishAgg._sum.quantity)
        : 0;
    const speciesAgg = await prisma.catchEntry.groupBy({
        by: ['fish'],
        where: { userId },
    });
    const totalSpecies = speciesAgg.length;
    const [posts, sessions, followers, following] = await Promise.all([
        prisma.feedPost.count({ where: { userId } }),
        prisma.fishingSession.count({ where: { userId } }),
        prisma.follow.findMany({
            where: { followingId: userId },
            select: { followerId: true },
        }),
        prisma.follow.findMany({
            where: { followerId: userId },
            select: { followingId: true },
        }),
    ]);
    const followerSet = new Set(followers.map((f) => f.followerId));
    const followingSet = new Set(following.map((f) => f.followingId));
    let friendsCount = 0;
    for (const id of followingSet) {
        if (followerSet.has(id))
            friendsCount += 1;
    }
    const topFishAgg = await prisma.catchEntry.groupBy({
        by: ['fish'],
        where: { userId },
        _sum: { quantity: true },
        orderBy: { _sum: { quantity: 'desc' } },
        take: 5,
    });
    const biggest = await prisma.catchEntry.findFirst({
        where: { userId, lengthCm: { not: null } },
        orderBy: { lengthCm: 'desc' },
        select: { fish: true, lengthCm: true },
    });
    const heaviest = await prisma.catchEntry.findFirst({
        where: { userId, weightKg: { not: null } },
        orderBy: { weightKg: 'desc' },
        select: { fish: true, weightKg: true },
    });
    const sessionsRaw = await prisma.fishingSession.findMany({
        where: { userId },
        select: {
            spotId: true,
            spot: { select: { id: true, name: true, isPrivate: true } },
        },
    });
    const spotCount = new Map();
    for (const s of sessionsRaw) {
        if (s.spot.isPrivate)
            continue;
        const existing = spotCount.get(s.spotId);
        if (existing) {
            existing.sessions += 1;
        }
        else {
            spotCount.set(s.spotId, {
                id: s.spot.id,
                name: s.spot.name,
                sessions: 1,
            });
        }
    }
    const favoriteSpots = [...spotCount.values()]
        .sort((a, b) => b.sessions - a.sessions)
        .slice(0, 3);
    const publicPostsRaw = await prisma.feedPost.findMany({
        where: { userId },
        orderBy: [{ createdAt: 'desc' }],
        take: 500,
        select: {
            id: true,
            fish: true,
            photoUrl: true,
            lengthCm: true,
            weightKg: true,
            createdAt: true,
            spot: { select: { name: true } },
            _count: { select: { likes: true, reports: true } },
        },
    });
    const publicPosts = publicPostsRaw.filter((p) => p._count.reports < appConfig.feed.reportHideThreshold);
    const postsByFish = new Map();
    for (const p of publicPosts) {
        if (!p.photoUrl)
            continue;
        const list = postsByFish.get(p.fish) ?? [];
        list.push(p);
        postsByFish.set(p.fish, list);
    }
    function pickHero(list) {
        const withLength = list.filter((p) => p.lengthCm != null);
        if (withLength.length > 0) {
            return withLength.sort((a, b) => (b.lengthCm ?? 0) - (a.lengthCm ?? 0))[0];
        }
        const withWeight = list.filter((p) => p.weightKg != null);
        if (withWeight.length > 0) {
            return withWeight.sort((a, b) => (b.weightKg ?? 0) - (a.weightKg ?? 0))[0];
        }
        return list.sort((a, b) => b._count.likes - a._count.likes)[0];
    }
    const publicFishDex = [...postsByFish.entries()].map(([fish, list]) => {
        const hero = pickHero(list);
        const bestLength = list.reduce((max, p) => {
            if (p.lengthCm == null)
                return max;
            return max == null || p.lengthCm > max ? p.lengthCm : max;
        }, null);
        const bestWeight = list.reduce((max, p) => {
            if (p.weightKg == null)
                return max;
            return max == null || p.weightKg > max ? p.weightKg : max;
        }, null);
        const photos = list
            .sort((a, b) => b._count.likes - a._count.likes)
            .slice(0, 6)
            .map((p) => ({
            id: p.id,
            photoUrl: p.photoUrl,
            spotName: p.spot.name,
            createdAt: p.createdAt,
            lengthCm: p.lengthCm,
            weightKg: p.weightKg,
        }));
        return {
            fish,
            count: list.length,
            bestLengthCm: bestLength,
            bestWeightKg: bestWeight,
            heroPhotoUrl: hero.photoUrl,
            photos,
        };
    });
    const publicRecordLongest = publicPosts
        .filter((p) => p.lengthCm != null)
        .sort((a, b) => (b.lengthCm ?? 0) - (a.lengthCm ?? 0))[0];
    const publicRecordHeaviest = publicPosts
        .filter((p) => p.weightKg != null)
        .sort((a, b) => (b.weightKg ?? 0) - (a.weightKg ?? 0))[0];
    const publicRecord = publicRecordLongest ?? publicRecordHeaviest;
    res.json({
        id: user.id,
        username: user.username,
        xp: user.xp,
        stats: {
            totalFish,
            totalSpecies,
            posts,
            sessions,
            followers: followerSet.size,
            following: followingSet.size,
            friends: friendsCount,
        },
        biggestLabel: biggest?.lengthCm != null
            ? `${biggest.fish} ${biggest.lengthCm} cm`
            : null,
        heaviestLabel: heaviest?.weightKg != null
            ? `${heaviest.fish} ${heaviest.weightKg} kg`
            : null,
        topFish: topFishAgg.map((row) => ({
            fish: row.fish,
            count: row._sum.quantity ? Number(row._sum.quantity) : 0,
        })),
        favoriteSpots,
        publicFishDex,
        publicRecord: publicRecord == null
            ? null
            : {
                fish: publicRecord.fish,
                lengthCm: publicRecord.lengthCm,
                weightKg: publicRecord.weightKg,
                photoUrl: publicRecord.photoUrl,
            },
    });
}));
