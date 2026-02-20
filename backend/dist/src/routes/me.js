import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { appConfig } from '../appConfig.js';
import { requireAuth } from '../middleware/requireAuth.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { getPublicQuota, tryAutoPromote } from '../services/trustService.js';
import { normalizeNameKeySearch } from '../services/nameKeySearch.js';
export const meRouter = Router();
function normalizeNameKey(name) {
    return name.trim().replace(/\s+/g, ' ').toLowerCase();
}
meRouter.get('/', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    await tryAutoPromote(userId);
    const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { id: true, email: true, username: true, xp: true, createdAt: true, trustLevel: true },
    });
    const quota = await getPublicQuota(userId);
    res.json({
        ...user,
        trust: {
            level: quota.trustLevel,
            dailyCap: quota.cap,
            remainingToday: quota.remaining,
            cooldownSecondsRemaining: quota.cooldownRemainingSeconds,
            ageDays: quota.ageDays,
            requiredCleanPostsForTrusted: appConfig.trust.requiredCleanPublicPostsForTrusted,
            minAccountAgeDaysForTrusted: appConfig.trust.minAccountAgeDaysForTrusted,
        },
    });
}));
meRouter.get('/waters', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const items = await prisma.savedWater.findMany({
        where: { userId },
        orderBy: { createdAt: 'desc' },
        select: {
            id: true,
            name: true,
            nameKey: true,
            nameKeySearch: true,
            spotId: true,
            centroidLat: true,
            centroidLng: true,
            createdAt: true,
            spot: { select: { isPrivate: true, hydroFeatureId: true } },
        },
    });
    res.json({
        items: items.map((it) => ({
            id: it.id,
            name: it.name,
            nameKey: it.nameKey,
            nameKeySearch: it.nameKeySearch ?? null,
            spotId: it.spotId,
            hydroFeatureId: it.spot.hydroFeatureId ?? null,
            centroidLat: it.centroidLat,
            centroidLng: it.centroidLng,
            createdAt: it.createdAt,
            isPrivate: it.spot.isPrivate,
        })),
    });
}));
meRouter.post('/waters', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        name: z.string().min(2).max(120),
        centroidLat: z.number().min(-90).max(90),
        centroidLng: z.number().min(-180).max(180),
        hydroFeatureId: z.string().min(1).optional(),
        isPrivate: z.boolean().optional().default(false),
    })
        .parse(req.body);
    const name = body.name.trim().replace(/\s+/g, ' ');
    const nameKey = normalizeNameKey(name);
    const nameKeySearch = normalizeNameKeySearch(nameKey);
    const hydroFeatureId = body.isPrivate || !body.hydroFeatureId ? null : body.hydroFeatureId;
    const existing = await prisma.savedWater.count({ where: { userId } });
    const already = await prisma.savedWater.findFirst({
        where: {
            userId,
            OR: [
                ...(hydroFeatureId
                    ? [{ spot: { hydroFeatureId } }]
                    : []),
                { nameKeySearch },
                { nameKey },
            ],
        },
        select: { id: true, nameKey: true, spotId: true },
    });
    if (!already && existing >= appConfig.waters.maxSavedPerUser) {
        res.status(400).json({
            error: `Limit zapisanych wód: ${appConfig.waters.maxSavedPerUser}`,
        });
        return;
    }
    const existingSpot = await prisma.fishingSpot.findFirst({
        where: {
            ownerId: userId,
            OR: [
                ...(hydroFeatureId ? [{ hydroFeatureId }] : []),
                { nameKeySearch },
                { nameKey },
            ],
        },
        select: { id: true, nameKey: true, hydroFeatureId: true },
    });
    const canonicalSpotNameKey = existingSpot?.nameKey ?? nameKey;
    const spot = await prisma.fishingSpot.upsert({
        where: { ownerId_nameKey: { ownerId: userId, nameKey: canonicalSpotNameKey } },
        update: {
            name,
            lat: body.centroidLat,
            lng: body.centroidLng,
            isPrivate: body.isPrivate,
            nameKeySearch,
            hydroFeatureId,
        },
        create: {
            ownerId: userId,
            name,
            nameKey: canonicalSpotNameKey,
            nameKeySearch,
            hydroFeatureId,
            lat: body.centroidLat,
            lng: body.centroidLng,
            isPrivate: body.isPrivate,
        },
        select: { id: true },
    });
    const canonicalSavedNameKey = already?.nameKey ?? nameKey;
    await prisma.savedWater.upsert({
        where: { userId_nameKey: { userId, nameKey: canonicalSavedNameKey } },
        update: {
            name,
            spotId: spot.id,
            centroidLat: body.centroidLat,
            centroidLng: body.centroidLng,
            nameKeySearch,
        },
        create: {
            userId,
            name,
            nameKey: canonicalSavedNameKey,
            nameKeySearch,
            spotId: spot.id,
            centroidLat: body.centroidLat,
            centroidLng: body.centroidLng,
        },
    });
    const items = await prisma.savedWater.findMany({
        where: { userId },
        orderBy: { createdAt: 'desc' },
        select: {
            id: true,
            name: true,
            nameKey: true,
            nameKeySearch: true,
            spotId: true,
            centroidLat: true,
            centroidLng: true,
            createdAt: true,
            spot: { select: { isPrivate: true, hydroFeatureId: true } },
        },
    });
    res.json({
        items: items.map((it) => ({
            id: it.id,
            name: it.name,
            nameKey: it.nameKey,
            nameKeySearch: it.nameKeySearch ?? null,
            spotId: it.spotId,
            hydroFeatureId: it.spot.hydroFeatureId ?? null,
            centroidLat: it.centroidLat,
            centroidLng: it.centroidLng,
            createdAt: it.createdAt,
            isPrivate: it.spot.isPrivate,
        })),
    });
}));
meRouter.delete('/waters/:nameKey', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const nameKey = z.string().min(1).max(200).parse(req.params.nameKey);
    await prisma.savedWater.deleteMany({ where: { userId, nameKey } });
    // Do not delete FishingSpot here – user history (sessions/catches) must remain intact,
    // so that re-adding the same water reuses existing stats.
    res.status(204).send();
}));
meRouter.get('/follows', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const items = await prisma.follow.findMany({
        where: { followerId: userId },
        orderBy: { createdAt: 'desc' },
        take: 200,
        select: {
            followingId: true,
            createdAt: true,
            following: { select: { id: true, username: true, xp: true } },
        },
    });
    res.json({
        items: items.map((it) => ({
            id: it.following.id,
            username: it.following.username,
            xp: it.following.xp,
            createdAt: it.createdAt,
        })),
    });
}));
meRouter.post('/follows/:id', requireAuth, asyncHandler(async (req, res) => {
    const followerId = req.auth.userId;
    const followingId = z.string().min(1).parse(req.params.id);
    if (followingId === followerId) {
        return res.status(400).json({ error: 'Cannot follow yourself' });
    }
    await prisma.follow.upsert({
        where: { followerId_followingId: { followerId, followingId } },
        update: {},
        create: { followerId, followingId },
        select: { id: true },
    });
    res.status(204).send();
}));
meRouter.delete('/follows/:id', requireAuth, asyncHandler(async (req, res) => {
    const followerId = req.auth.userId;
    const followingId = z.string().min(1).parse(req.params.id);
    await prisma.follow.deleteMany({
        where: { followerId, followingId },
    });
    res.status(204).send();
}));
meRouter.post('/process-pending', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const cutoff = new Date(Date.now() - appConfig.trust.pendingAutoPublishSeconds * 1000);
    const pending = await prisma.catchEntry.findMany({
        where: {
            userId,
            publishStatus: 'PENDING',
            publishRequestedAt: { not: null, lt: cutoff },
        },
        orderBy: { publishRequestedAt: 'asc' },
        take: 10,
        select: {
            id: true,
            spotId: true,
            fish: true,
            photoUrl: true,
            lengthCm: true,
            weightKg: true,
            shareXpGranted: true,
        },
    });
    let published = 0;
    for (const c of pending) {
        if (!c.photoUrl)
            continue;
        try {
            await prisma.$transaction(async (tx) => {
                const exists = await tx.feedPost.findFirst({
                    where: { catchId: c.id },
                    select: { id: true },
                });
                if (exists)
                    return;
                await tx.feedPost.create({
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
                await tx.catchEntry.update({
                    where: { id: c.id },
                    data: {
                        publishStatus: 'PUBLISHED',
                        publishMessage: 'Opublikowano.',
                        shareXpGranted: true,
                    },
                    select: { id: true },
                });
                if (!c.shareXpGranted) {
                    await tx.user.update({
                        where: { id: userId },
                        data: { xp: { increment: appConfig.xp.shareCatch } },
                        select: { id: true },
                    });
                }
            });
            published += 1;
        }
        catch {
            // ignore single-item errors
        }
    }
    await tryAutoPromote(userId);
    res.json({ ok: true, published });
}));
meRouter.get('/notifications/unread-count', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const count = await prisma.notification.count({
        where: { recipientId: userId, readAt: null },
    });
    res.json({ unread: count });
}));
meRouter.get('/notifications', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const query = z
        .object({
        limit: z.coerce.number().min(1).max(100).default(30),
        cursorCreatedAt: z.string().datetime().optional(),
        cursorId: z.string().optional(),
    })
        .parse(req.query);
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
    const items = await prisma.notification.findMany({
        where: { recipientId: userId, ...cursorClause },
        orderBy: [
            { createdAt: 'desc' },
            { id: 'desc' },
        ],
        take: query.limit + 1,
        select: {
            id: true,
            type: true,
            createdAt: true,
            readAt: true,
            postId: true,
            actor: { select: { username: true } },
            post: {
                select: {
                    id: true,
                    fish: true,
                    photoUrl: true,
                    spot: { select: { name: true } },
                },
            },
        },
    });
    const limited = items.slice(0, query.limit);
    const next = items.length > query.limit ? limited[limited.length - 1] : null;
    res.json({
        items: limited.map((n) => ({
            id: n.id,
            type: n.type,
            createdAt: n.createdAt,
            readAt: n.readAt,
            actorUsername: n.actor.username,
            postId: n.postId,
            post: n.post
                ? {
                    id: n.post.id,
                    fish: n.post.fish,
                    photoUrl: n.post.photoUrl,
                    spotName: n.post.spot.name,
                }
                : null,
        })),
        nextCursor: next
            ? { createdAt: next.createdAt.toISOString(), id: next.id }
            : null,
    });
}));
meRouter.post('/notifications/mark-read', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        ids: z.array(z.string().min(1)).max(200).optional(),
        all: z.boolean().optional(),
    })
        .parse(req.body);
    const now = new Date();
    if (body.all) {
        await prisma.notification.updateMany({
            where: { recipientId: userId, readAt: null },
            data: { readAt: now },
        });
        return res.json({ ok: true });
    }
    const ids = body.ids ?? [];
    if (ids.length === 0)
        return res.json({ ok: true });
    await prisma.notification.updateMany({
        where: { recipientId: userId, id: { in: ids } },
        data: { readAt: now },
    });
    res.json({ ok: true });
}));
