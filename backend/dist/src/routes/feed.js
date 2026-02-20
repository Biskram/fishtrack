import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { requireAuth } from '../middleware/requireAuth.js';
import { optionalAuth } from '../middleware/optionalAuth.js';
import { appConfig } from '../appConfig.js';
import { asyncHandler } from '../utils/asyncHandler.js';
export const feedRouter = Router();
feedRouter.get('/', optionalAuth, asyncHandler(async (req, res) => {
    const query = z
        .object({
        scope: z.enum(['national', 'local']).default('national'),
        days: z.coerce.number().min(1).max(30).default(3),
        limit: z.coerce.number().min(1).max(200).default(appConfig.feed.pageSize),
        lat: z.coerce.number().min(-90).max(90).optional(),
        lng: z.coerce.number().min(-180).max(180).optional(),
        radiusKm: z.coerce.number().min(1).max(200).default(50),
        cursorCreatedAt: z.string().datetime().optional(),
        cursorId: z.string().optional(),
    })
        .parse(req.query);
    const since = new Date(Date.now() - 1000 * 60 * 60 * 24 * query.days);
    const spotWhere = {};
    if (query.scope === 'local') {
        if (query.lat == null || query.lng == null) {
            return res.status(400).json({ error: 'Missing lat/lng for local feed' });
        }
        const dLat = query.radiusKm / 111.0;
        const cosLat = Math.max(0.2, Math.abs(Math.cos((query.lat * Math.PI) / 180)));
        const dLng = query.radiusKm / (111.0 * cosLat);
        spotWhere.lat = { gte: query.lat - dLat, lte: query.lat + dLat };
        spotWhere.lng = { gte: query.lng - dLng, lte: query.lng + dLng };
    }
    const cursorClause = query.cursorCreatedAt && query.cursorId
        ? {
            OR: [
                { createdAt: { lt: new Date(query.cursorCreatedAt) } },
                {
                    createdAt: new Date(query.cursorCreatedAt),
                    id: { lt: query.cursorId },
                },
            ],
        }
        : {};
    const postsRaw = await prisma.feedPost.findMany({
        where: {
            createdAt: { gte: since },
            ...(query.scope === 'local' ? { spot: spotWhere } : {}),
            ...cursorClause,
        },
        orderBy: [
            { createdAt: 'desc' },
            { id: 'desc' },
        ],
        take: query.limit + 1,
        select: {
            id: true,
            fish: true,
            photoUrl: true,
            lengthCm: true,
            weightKg: true,
            createdAt: true,
            spotId: true,
            user: { select: { username: true } },
            spot: { select: { name: true, region: true, lat: true, lng: true, hydroFeatureId: true } },
            catch: { select: { baitType: true, baitColor: true, method: true } },
            _count: { select: { likes: true, comments: true, reports: true } },
        },
    });
    const userId = req.auth?.userId ?? null;
    const liked = new Set();
    if (userId) {
        const likes = await prisma.like.findMany({
            where: { userId, postId: { in: postsRaw.map((p) => p.id) } },
            select: { postId: true },
        });
        for (const l of likes)
            liked.add(l.postId);
    }
    const filtered = postsRaw.filter((p) => p._count.reports < appConfig.feed.reportHideThreshold);
    const limited = filtered.slice(0, query.limit);
    const next = filtered.length > query.limit ? limited[limited.length - 1] : null;
    res.json({
        items: limited.map((p) => ({
            id: p.id,
            fish: p.fish,
            photoUrl: p.photoUrl,
            lengthCm: p.lengthCm,
            weightKg: p.weightKg,
            createdAt: p.createdAt,
            username: p.user.username,
            spotId: p.spotId,
            spotName: p.spot.name,
            hydroFeatureId: p.spot.hydroFeatureId ?? null,
            region: p.spot.region ?? 'Polska',
            lat: p.spot.lat,
            lng: p.spot.lng,
            likes: p._count.likes,
            comments: p._count.comments,
            likedByMe: userId ? liked.has(p.id) : false,
            baitType: p.catch?.baitType ?? null,
            baitColor: p.catch?.baitColor ?? null,
            method: p.catch?.method ?? null,
        })),
        nextCursor: next
            ? {
                createdAt: next.createdAt.toISOString(),
                id: next.id,
            }
            : null,
    });
}));
feedRouter.post('/', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        catchId: z.string().min(1).optional(),
        spotId: z.string().min(1).optional(),
        fish: z.string().min(2).max(64).optional(),
        photoUrl: z.string().url().optional(),
        lengthCm: z.number().int().min(1).max(300).optional(),
        weightKg: z.number().min(0.01).max(200).optional(),
    })
        .parse(req.body);
    const now = new Date();
    const dayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const dayEnd = new Date(dayStart.getTime() + 1000 * 60 * 60 * 24);
    const postedToday = await prisma.feedPost.count({
        where: { userId, createdAt: { gte: dayStart, lt: dayEnd } },
    });
    if (postedToday >= appConfig.feed.maxPostsPerDay) {
        return res.status(409).json({ error: 'Daily feed post limit reached' });
    }
    if (body.catchId) {
        const c = await prisma.catchEntry.findUnique({
            where: { id: body.catchId },
            select: {
                id: true,
                userId: true,
                spotId: true,
                fish: true,
                photoUrl: true,
                photoSource: true,
                sharedPublic: true,
                lengthCm: true,
                weightKg: true,
                spot: { select: { isPrivate: true } },
            },
        });
        if (!c || c.userId !== userId)
            return res.status(404).json({ error: 'Catch not found' });
        if (!c.photoUrl)
            return res.status(400).json({ error: 'Catch has no photoUrl' });
        if (c.photoSource !== 'CAMERA') {
            return res.status(400).json({ error: 'Only in-app camera photos can be posted to feed' });
        }
        if (c.spot?.isPrivate) {
            return res.status(400).json({ error: 'Private spot cannot be posted to feed' });
        }
        const existing = await prisma.feedPost.findFirst({ where: { catchId: c.id }, select: { id: true } });
        if (existing)
            return res.status(409).json({ error: 'Already posted' });
        const post = await prisma.$transaction(async (tx) => {
            let xpGained = 0;
            if (!c.sharedPublic) {
                await tx.catchEntry.update({ where: { id: c.id }, data: { sharedPublic: true } });
                await tx.user.update({
                    where: { id: userId },
                    data: { xp: { increment: appConfig.xp.shareCatch } },
                });
                xpGained += appConfig.xp.shareCatch;
            }
            const created = await tx.feedPost.create({
                data: {
                    userId,
                    spotId: c.spotId,
                    catchId: c.id,
                    fish: c.fish,
                    photoUrl: c.photoUrl,
                    lengthCm: c.lengthCm,
                    weightKg: c.weightKg,
                },
                select: { id: true },
            });
            return { id: created.id, xpGained };
        });
        return res.status(201).json(post);
    }
    if (!body.spotId || !body.fish || !body.photoUrl) {
        return res.status(400).json({ error: 'Missing spotId/fish/photoUrl (or provide catchId)' });
    }
    const spotId = body.spotId;
    const fish = body.fish;
    const photoUrl = body.photoUrl;
    const spot = await prisma.fishingSpot.findFirst({
        where: { id: spotId, ownerId: userId },
        select: { isPrivate: true },
    });
    if (!spot)
        return res.status(404).json({ error: 'Spot not found' });
    if (spot.isPrivate)
        return res.status(400).json({ error: 'Private spot cannot be posted to feed' });
    const post = await prisma.$transaction(async (tx) => {
        const created = await tx.feedPost.create({
            data: {
                userId,
                spotId,
                fish,
                photoUrl,
                lengthCm: body.lengthCm,
                weightKg: body.weightKg,
            },
            select: { id: true },
        });
        await tx.user.update({ where: { id: userId }, data: { xp: { increment: appConfig.xp.shareCatch } } });
        return { id: created.id, xpGained: appConfig.xp.shareCatch };
    });
    return res.status(201).json(post);
}));
feedRouter.post('/:id/like', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const post = await prisma.feedPost.findUnique({
        where: { id },
        select: { id: true, userId: true, xp10Granted: true, xp25Granted: true, xp50Granted: true },
    });
    if (!post)
        return res.status(404).json({ error: 'Post not found' });
    if (post.userId === userId)
        return res.status(400).json({ error: 'Cannot like your own post' });
    try {
        await prisma.$transaction(async (tx) => {
            const created = await tx.like.create({
                data: { userId, postId: id },
                select: { id: true },
            });
            // Notification for the post owner (skip if already exists).
            await tx.notification.upsert({
                where: {
                    recipientId_actorId_postId_type: {
                        recipientId: post.userId,
                        actorId: userId,
                        postId: id,
                        type: 'LIKE',
                    },
                },
                update: { createdAt: new Date() },
                create: {
                    recipientId: post.userId,
                    actorId: userId,
                    postId: id,
                    type: 'LIKE',
                },
                select: { id: true },
            });
            const likesCount = await tx.like.count({ where: { postId: id } });
            const flags = await tx.feedPost.findUnique({
                where: { id },
                select: { xp10Granted: true, xp25Granted: true, xp50Granted: true },
            });
            if (!flags)
                return;
            let xpGained = 0;
            const nextFlags = {};
            for (const m of appConfig.xp.likeMilestones) {
                if (m.likes === 10 && likesCount >= 10 && !flags.xp10Granted) {
                    xpGained += m.xp;
                    nextFlags.xp10Granted = true;
                }
                if (m.likes === 25 && likesCount >= 25 && !flags.xp25Granted) {
                    xpGained += m.xp;
                    nextFlags.xp25Granted = true;
                }
                if (m.likes === 50 && likesCount >= 50 && !flags.xp50Granted) {
                    xpGained += m.xp;
                    nextFlags.xp50Granted = true;
                }
            }
            if (Object.keys(nextFlags).length > 0) {
                await tx.feedPost.update({ where: { id }, data: nextFlags });
            }
            if (xpGained > 0) {
                await tx.user.update({
                    where: { id: post.userId },
                    data: { xp: { increment: xpGained } },
                });
            }
        });
    }
    catch {
        // Already liked or post missing.
    }
    const likes = await prisma.like.count({ where: { postId: id } });
    res.json({ liked: true, likes });
}));
feedRouter.delete('/:id/like', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const like = await prisma.like.findFirst({
        where: { userId, postId: id },
        select: { id: true },
    });
    if (like) {
        await prisma.like.delete({ where: { id: like.id } });
    }
    const likes = await prisma.like.count({ where: { postId: id } });
    res.json({ liked: false, likes });
}));
feedRouter.get('/:id/comments', asyncHandler(async (req, res) => {
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const comments = await prisma.comment.findMany({
        where: { postId: id },
        orderBy: { createdAt: 'asc' },
        take: 100,
        select: {
            id: true,
            text: true,
            createdAt: true,
            user: { select: { username: true } },
        },
    });
    res.json(comments.map((c) => ({
        id: c.id,
        text: c.text,
        createdAt: c.createdAt,
        username: c.user.username,
    })));
}));
feedRouter.post('/:id/comments', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z.object({ text: z.string().min(1).max(240) }).parse(req.body);
    const post = await prisma.feedPost.findUnique({
        where: { id },
        select: { id: true, userId: true },
    });
    if (!post)
        return res.status(404).json({ error: 'Post not found' });
    const comment = await prisma.comment.create({
        data: { userId, postId: id, text: body.text },
        select: { id: true, createdAt: true },
    });
    if (post.userId !== userId) {
        // Best-effort notification.
        try {
            await prisma.notification.create({
                data: {
                    recipientId: post.userId,
                    actorId: userId,
                    postId: id,
                    type: 'COMMENT',
                },
                select: { id: true },
            });
        }
        catch {
            // ignore duplicates
        }
    }
    res.status(201).json(comment);
}));
feedRouter.post('/:id/report', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z.object({ reason: z.string().min(1).max(200).optional() }).parse(req.body);
    const post = await prisma.feedPost.findUnique({
        where: { id },
        select: { id: true, userId: true },
    });
    if (!post)
        return res.status(404).json({ error: 'Post not found' });
    if (post.userId === userId)
        return res.status(400).json({ error: 'Cannot report your own post' });
    await prisma.feedPostReport.upsert({
        where: { userId_postId: { userId, postId: id } },
        create: { userId, postId: id, reason: body.reason ?? null },
        update: { reason: body.reason ?? undefined },
        select: { id: true },
    });
    res.status(201).json({ ok: true });
}));
