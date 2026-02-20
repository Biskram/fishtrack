import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { requireAuth } from '../middleware/requireAuth.js';
import { HttpError } from '../utils/httpError.js';
import { appConfig } from '../appConfig.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { decidePublish, hashPhotoUrl, tryAutoPromote } from '../services/trustService.js';
export const sessionsRouter = Router();
function dayKey(dt) {
    const d = new Date(dt.getFullYear(), dt.getMonth(), dt.getDate());
    const y = String(d.getFullYear()).padStart(4, '0');
    const m = String(d.getMonth() + 1).padStart(2, '0');
    const dd = String(d.getDate()).padStart(2, '0');
    return `${y}-${m}-${dd}`;
}
async function uniqueCompletedFishingDaysAtSpot(userId, spotId) {
    const sessions = await prisma.fishingSession.findMany({
        where: { userId, spotId, endedAt: { not: null }, catches: { some: {} } },
        select: { startedAt: true },
    });
    const days = new Set(sessions.map((s) => dayKey(s.startedAt)));
    return days.size;
}
function dayBounds(now) {
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const end = new Date(start.getTime() + 1000 * 60 * 60 * 24);
    return { start, end };
}
sessionsRouter.get('/active', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const session = await prisma.fishingSession.findFirst({
        where: { userId, endedAt: null },
        orderBy: { startedAt: 'desc' },
        select: {
            id: true,
            method: true,
            startedAt: true,
            spot: { select: { id: true, name: true, lat: true, lng: true, region: true } },
            catches: {
                orderBy: { createdAt: 'desc' },
                select: {
                    id: true,
                    method: true,
                    fish: true,
                    quantity: true,
                    photoUrl: true,
                    photoSource: true,
                    publishStatus: true,
                    publishMessage: true,
                    lengthCm: true,
                    weightKg: true,
                    baitType: true,
                    baitColor: true,
                    countedForStats: true,
                    createdAt: true,
                },
            },
        },
    });
    res.json(session);
}));
sessionsRouter.get('/', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const query = z
        .object({
        limit: z.coerce.number().min(1).max(200).default(50),
        includeActive: z
            .string()
            .optional()
            .transform((v) => v === 'true')
            .default('false'),
        includeCatches: z
            .string()
            .optional()
            .transform((v) => v === 'true')
            .default('false'),
        cursorStartedAt: z.string().datetime().optional(),
        cursorId: z.string().optional(),
    })
        .parse(req.query);
    const cursorClause = query.cursorStartedAt && query.cursorId
        ? {
            OR: [
                { startedAt: { lt: new Date(query.cursorStartedAt) } },
                {
                    startedAt: new Date(query.cursorStartedAt),
                    id: { lt: query.cursorId },
                },
            ],
        }
        : {};
    const sessions = await prisma.fishingSession.findMany({
        where: {
            userId,
            ...(query.includeActive ? {} : { endedAt: { not: null } }),
            ...cursorClause,
        },
        orderBy: [
            { startedAt: 'desc' },
            { id: 'desc' },
        ],
        take: query.limit + 1,
        select: {
            id: true,
            method: true,
            startedAt: true,
            endedAt: true,
            shared: true,
            spot: { select: { id: true, name: true, lat: true, lng: true, region: true } },
            _count: { select: { catches: true } },
            ...(query.includeCatches
                ? {
                    catches: {
                        orderBy: { createdAt: 'desc' },
                        select: {
                            id: true,
                            method: true,
                            fish: true,
                            quantity: true,
                            photoUrl: true,
                            photoSource: true,
                            publishStatus: true,
                            publishMessage: true,
                            lengthCm: true,
                            weightKg: true,
                            baitType: true,
                            baitColor: true,
                            countedForStats: true,
                            createdAt: true,
                        },
                    },
                }
                : {}),
        },
    });
    const limited = sessions.slice(0, query.limit);
    const next = sessions.length > query.limit ? limited[limited.length - 1] : null;
    res.json({
        items: limited.map((s) => ({
            id: s.id,
            method: s.method,
            startedAt: s.startedAt,
            endedAt: s.endedAt,
            shared: s.shared,
            spot: s.spot,
            catchesCount: s._count.catches,
            catches: query.includeCatches ? s.catches : undefined,
        })),
        nextCursor: next
            ? { startedAt: next.startedAt.toISOString(), id: next.id }
            : null,
    });
}));
sessionsRouter.get('/:id', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const session = await prisma.fishingSession.findUnique({
        where: { id },
        select: {
            id: true,
            userId: true,
            method: true,
            startedAt: true,
            endedAt: true,
            shared: true,
            spot: { select: { id: true, name: true, lat: true, lng: true, region: true } },
            catches: {
                orderBy: { createdAt: 'desc' },
                select: {
                    id: true,
                    method: true,
                    fish: true,
                    quantity: true,
                    photoUrl: true,
                    photoSource: true,
                    publishStatus: true,
                    publishMessage: true,
                    lengthCm: true,
                    weightKg: true,
                    baitType: true,
                    baitColor: true,
                    countedForStats: true,
                    createdAt: true,
                },
            },
        },
    });
    if (!session || session.userId !== userId)
        throw new HttpError(404, 'Session not found');
    res.json(session);
}));
sessionsRouter.post('/start', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        spotId: z.string().min(1),
    })
        .parse(req.body);
    const existing = await prisma.fishingSession.findFirst({
        where: { userId, endedAt: null },
        select: { id: true },
    });
    if (existing)
        throw new HttpError(409, 'Active session already exists');
    const session = await prisma.fishingSession.create({
        data: { userId, spotId: body.spotId, method: null },
        select: {
            id: true,
            method: true,
            startedAt: true,
            spot: { select: { id: true, name: true, lat: true, lng: true, region: true } },
        },
    });
    res.status(201).json(session);
}));
sessionsRouter.post('/:id/catches', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z
        .object({
        method: z.enum(['SPINNING', 'FLOAT', 'BOTTOM']),
        fish: z.string().min(2).max(64),
        photoUrl: z.string().url(),
        photoSource: z.enum(['CAMERA', 'GALLERY']).optional().default('CAMERA'),
        capturedAt: z.string().datetime().optional(),
        lengthCm: z.number().int().min(1).max(300).optional(),
        weightKg: z.number().min(0.01).max(200).optional(),
        baitType: z.string().min(1).max(64).optional(),
        baitColor: z.string().min(1).max(64).optional(),
        sharePublic: z.boolean().optional().default(false),
    })
        .parse(req.body);
    const session = await prisma.fishingSession.findUnique({
        where: { id },
        select: { id: true, userId: true, endedAt: true, spotId: true },
    });
    if (!session || session.userId !== userId)
        throw new HttpError(404, 'Session not found');
    if (session.endedAt)
        throw new HttpError(409, 'Session already ended');
    const spotMeta = await prisma.fishingSpot.findUnique({
        where: { id: session.spotId },
        select: { isPrivate: true },
    });
    const isPrivateSpot = spotMeta?.isPrivate === true;
    const now = new Date();
    const { start, end } = dayBounds(now);
    const fish = body.fish.trim();
    const baitType = body.baitType?.trim();
    const capturedAt = body.capturedAt ? new Date(body.capturedAt) : null;
    const firstOfSpeciesToday = (await prisma.catchEntry.count({
        where: { userId, fish, createdAt: { gte: start, lt: end } },
    })) === 0;
    const everCaught = (await prisma.catchEntry.count({
        where: { userId, fish },
    })) === 0;
    const bonusSpecies = await prisma.catchEntry.findMany({
        where: { userId, createdAt: { gte: start, lt: end }, countedForStats: true },
        select: { fish: true },
        distinct: ['fish'],
    });
    const bonusSpeciesCount = bonusSpecies.length;
    const canGetBonus = !isPrivateSpot &&
        firstOfSpeciesToday &&
        bonusSpeciesCount < appConfig.sessions.maxSpeciesCountedPerDay;
    const hasBaitInfo = !!baitType && baitType.length > 0;
    const grantBonus = canGetBonus && hasBaitInfo;
    const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { trustLevel: true },
    });
    const trustLevel = (user?.trustLevel ?? 'NEW');
    const isCamera = body.photoSource === 'CAMERA';
    const shareRequested = body.sharePublic === true && isCamera && !isPrivateSpot;
    const photoHash = body.photoUrl ? hashPhotoUrl(body.photoUrl) : null;
    const publishDecision = isPrivateSpot
        ? { status: 'PRIVATE', message: 'Prywatna miejscówka — posty są wyłączone.' }
        : await decidePublish({
            userId,
            trustLevel,
            photoSource: body.photoSource,
            capturedAt: isCamera ? capturedAt : null,
            photoHash,
            shareRequested,
        });
    const entry = await prisma.$transaction(async (tx) => {
        const shouldShare = publishDecision.status !== 'PRIVATE' && shareRequested;
        const created = await tx.catchEntry.create({
            data: {
                userId,
                sessionId: session.id,
                spotId: session.spotId,
                method: body.method,
                fish,
                photoUrl: body.photoUrl,
                photoSource: body.photoSource,
                sharedPublic: shouldShare,
                publishStatus: publishDecision.status,
                publishRequestedAt: shouldShare ? now : null,
                publishMessage: publishDecision.message,
                photoHash,
                shareXpGranted: publishDecision.status === 'PUBLISHED',
                lengthCm: body.lengthCm,
                weightKg: body.weightKg,
                baitType: baitType,
                baitColor: body.baitColor?.trim(),
                countedForStats: grantBonus,
            },
            select: {
                id: true,
                method: true,
                fish: true,
                quantity: true,
                photoUrl: true,
                photoSource: true,
                publishStatus: true,
                publishMessage: true,
                lengthCm: true,
                weightKg: true,
                baitType: true,
                baitColor: true,
                countedForStats: true,
                createdAt: true,
            },
        });
        const shareXp = publishDecision.status === 'PUBLISHED' ? appConfig.xp.shareCatch : 0;
        const newSpeciesXp = everCaught ? appConfig.xp.fishDexNew : 0;
        const increment = appConfig.xp.catchWithPhoto +
            (grantBonus ? appConfig.xp.catchBonusWithBait : 0) +
            shareXp +
            newSpeciesXp;
        await tx.user.update({ where: { id: userId }, data: { xp: { increment } } });
        if (publishDecision.status === 'PUBLISHED') {
            await tx.feedPost.create({
                data: {
                    userId,
                    spotId: session.spotId,
                    catchId: created.id,
                    fish: created.fish,
                    photoUrl: created.photoUrl,
                    lengthCm: created.lengthCm,
                    weightKg: created.weightKg,
                },
                select: { id: true },
            });
        }
        return { created, xpGained: increment };
    });
    await tryAutoPromote(userId);
    res.status(201).json({
        ...entry.created,
        xpBonusGranted: grantBonus,
        xpGained: entry.xpGained,
    });
}));
sessionsRouter.post('/:id/quick-add', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z
        .object({
        method: z.enum(['SPINNING', 'FLOAT', 'BOTTOM']),
        fish: z.string().min(2).max(64),
        quantity: z.number().int().min(1).max(appConfig.sessions.maxQuickQuantityPerRequest).default(1),
    })
        .parse(req.body);
    const session = await prisma.fishingSession.findUnique({
        where: { id },
        select: { id: true, userId: true, endedAt: true, spotId: true },
    });
    if (!session || session.userId !== userId)
        throw new HttpError(404, 'Session not found');
    if (session.endedAt)
        throw new HttpError(409, 'Session already ended');
    const now = new Date();
    const fish = body.fish.trim();
    const quantity = body.quantity;
    const everCaught = (await prisma.catchEntry.count({
        where: { userId, fish },
    })) === 0;
    const cutoff = new Date(Date.now() - 60 * 1000);
    const minuteAgg = await prisma.catchEntry.aggregate({
        where: { userId, sessionId: session.id, createdAt: { gte: cutoff }, photoUrl: null },
        _sum: { quantity: true },
    });
    const minuteTotal = minuteAgg._sum.quantity ?? 0;
    if (minuteTotal + quantity > appConfig.sessions.maxQuickQuantityPerMinute) {
        throw new HttpError(429, 'Too many quick catches');
    }
    const fishAgg = await prisma.catchEntry.aggregate({
        where: { userId, sessionId: session.id, fish, photoUrl: null },
        _sum: { quantity: true },
    });
    const fishTotal = fishAgg._sum.quantity ?? 0;
    if (fishTotal + quantity > appConfig.sessions.maxQuickQuantityPerFishPerSession) {
        throw new HttpError(400, 'Too many catches of this fish in one session');
    }
    const created = await prisma.$transaction(async (tx) => {
        const c = await tx.catchEntry.create({
            data: {
                userId,
                sessionId: session.id,
                spotId: session.spotId,
                method: body.method,
                fish,
                quantity,
                photoUrl: null,
                photoSource: 'GALLERY',
                sharedPublic: false,
                publishStatus: 'PRIVATE',
                publishMessage: 'Szybkie dodanie (bez zdjęcia).',
                shareXpGranted: false,
                countedForStats: false,
            },
            select: {
                id: true,
                method: true,
                fish: true,
                quantity: true,
                photoUrl: true,
                photoSource: true,
                publishStatus: true,
                publishMessage: true,
                lengthCm: true,
                weightKg: true,
                baitType: true,
                baitColor: true,
                countedForStats: true,
                createdAt: true,
            },
        });
        const xpGained = everCaught ? appConfig.xp.fishDexNew : 0;
        if (xpGained > 0) {
            await tx.user.update({ where: { id: userId }, data: { xp: { increment: xpGained } } });
        }
        return { c, xpGained };
    });
    res.status(201).json({
        ...created.c,
        xpGained: created.xpGained,
    });
}));
sessionsRouter.post('/quick-catch', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        spotId: z.string().min(1),
        method: z.enum(['SPINNING', 'FLOAT', 'BOTTOM']),
        fish: z.string().min(2).max(64),
        photoUrl: z.string().url(),
        photoSource: z.enum(['CAMERA', 'GALLERY']).optional().default('CAMERA'),
        capturedAt: z.string().datetime().optional(),
        lengthCm: z.number().int().min(1).max(300).optional(),
        weightKg: z.number().min(0.01).max(200).optional(),
        baitType: z.string().min(1).max(64).optional(),
        baitColor: z.string().min(1).max(64).optional(),
        sharePublic: z.boolean().optional().default(false),
    })
        .parse(req.body);
    const spot = await prisma.fishingSpot.findFirst({
        where: { id: body.spotId, ownerId: userId },
        select: { id: true, isPrivate: true },
    });
    if (!spot)
        throw new HttpError(404, 'Spot not found');
    const isPrivateSpot = spot.isPrivate === true;
    const session = await prisma.fishingSession.create({
        data: { userId, spotId: body.spotId, method: null, startedAt: new Date(), endedAt: new Date() },
        select: { id: true, spotId: true },
    });
    // Reuse the same logic as /:id/catches by calling Prisma directly.
    const now = new Date();
    const fish = body.fish.trim();
    const baitType = body.baitType?.trim();
    const capturedAt = body.capturedAt ? new Date(body.capturedAt) : null;
    const isCamera = body.photoSource === 'CAMERA';
    const shareRequested = body.sharePublic === true && isCamera && !isPrivateSpot;
    const photoHash = body.photoUrl ? hashPhotoUrl(body.photoUrl) : null;
    const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { trustLevel: true },
    });
    const trustLevel = (user?.trustLevel ?? 'NEW');
    const publishDecision = isPrivateSpot
        ? { status: 'PRIVATE', message: 'Prywatna miejscówka — posty są wyłączone.' }
        : await decidePublish({
            userId,
            trustLevel,
            photoSource: body.photoSource,
            capturedAt: isCamera ? capturedAt : null,
            photoHash,
            shareRequested,
        });
    const { start, end } = dayBounds(now);
    const firstOfSpeciesToday = (await prisma.catchEntry.count({
        where: { userId, fish, createdAt: { gte: start, lt: end } },
    })) === 0;
    const everCaught = (await prisma.catchEntry.count({
        where: { userId, fish },
    })) === 0;
    const bonusSpecies = await prisma.catchEntry.findMany({
        where: { userId, createdAt: { gte: start, lt: end }, countedForStats: true },
        select: { fish: true },
        distinct: ['fish'],
    });
    const bonusSpeciesCount = bonusSpecies.length;
    const canGetBonus = !isPrivateSpot &&
        firstOfSpeciesToday &&
        bonusSpeciesCount < appConfig.sessions.maxSpeciesCountedPerDay;
    const hasBaitInfo = !!baitType && baitType.length > 0;
    const grantBonus = canGetBonus && hasBaitInfo;
    const created = await prisma.$transaction(async (tx) => {
        const shouldShare = publishDecision.status !== 'PRIVATE' && shareRequested;
        const c = await tx.catchEntry.create({
            data: {
                userId,
                sessionId: session.id,
                spotId: session.spotId,
                method: body.method,
                fish,
                photoUrl: body.photoUrl,
                photoSource: body.photoSource,
                sharedPublic: shouldShare,
                publishStatus: publishDecision.status,
                publishRequestedAt: shouldShare ? now : null,
                publishMessage: publishDecision.message,
                photoHash,
                shareXpGranted: publishDecision.status === 'PUBLISHED',
                lengthCm: body.lengthCm,
                weightKg: body.weightKg,
                baitType: baitType,
                baitColor: body.baitColor?.trim(),
                countedForStats: grantBonus,
            },
            select: {
                id: true,
                method: true,
                fish: true,
                quantity: true,
                photoUrl: true,
                photoSource: true,
                publishStatus: true,
                publishMessage: true,
                lengthCm: true,
                weightKg: true,
                baitType: true,
                baitColor: true,
                countedForStats: true,
                createdAt: true,
            },
        });
        const shareXp = publishDecision.status === 'PUBLISHED' ? appConfig.xp.shareCatch : 0;
        const newSpeciesXp = everCaught ? appConfig.xp.fishDexNew : 0;
        const increment = appConfig.xp.catchWithPhoto +
            (grantBonus ? appConfig.xp.catchBonusWithBait : 0) +
            shareXp +
            newSpeciesXp;
        await tx.user.update({ where: { id: userId }, data: { xp: { increment } } });
        if (publishDecision.status === 'PUBLISHED') {
            await tx.feedPost.create({
                data: {
                    userId,
                    spotId: session.spotId,
                    catchId: c.id,
                    fish: c.fish,
                    photoUrl: c.photoUrl,
                    lengthCm: c.lengthCm,
                    weightKg: c.weightKg,
                },
                select: { id: true },
            });
        }
        return { c, xpGained: increment };
    });
    await tryAutoPromote(userId);
    res.status(201).json({
        sessionId: session.id,
        catch: { ...created.c, xpBonusGranted: grantBonus },
        xpGained: created.xpGained,
    });
}));
sessionsRouter.post('/:id/end', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z.object({ sharePublicly: z.boolean().optional().default(false) }).parse(req.body);
    const session = await prisma.fishingSession.findUnique({
        where: { id },
        select: {
            id: true,
            userId: true,
            endedAt: true,
            shared: true,
            startedAt: true,
            spotId: true,
            method: true,
            spot: { select: { id: true, name: true, lat: true, lng: true, region: true } },
        },
    });
    if (!session || session.userId !== userId)
        throw new HttpError(404, 'Session not found');
    if (session.endedAt)
        throw new HttpError(409, 'Session already ended');
    const xpBefore = await prisma.user.findUnique({ where: { id: userId }, select: { xp: true } });
    const daysBefore = await uniqueCompletedFishingDaysAtSpot(userId, session.spotId);
    const ended = await prisma.$transaction(async (tx) => {
        const updated = await tx.fishingSession.update({
            where: { id: session.id },
            data: { endedAt: new Date(), shared: body.sharePublicly ? true : session.shared },
            select: { id: true, startedAt: true, endedAt: true, shared: true },
        });
        if (body.sharePublicly && !session.shared) {
            await tx.user.update({
                where: { id: userId },
                data: { xp: { increment: appConfig.xp.shareCatch } },
            });
        }
        return updated;
    });
    const daysAfter = await uniqueCompletedFishingDaysAtSpot(userId, session.spotId);
    const xpAfter = await prisma.user.findUnique({ where: { id: userId }, select: { xp: true } });
    const catches = await prisma.catchEntry.findMany({
        where: { sessionId: session.id },
        orderBy: { createdAt: 'desc' },
        select: {
            id: true,
            method: true,
            fish: true,
            photoUrl: true,
            photoSource: true,
            publishStatus: true,
            publishMessage: true,
            lengthCm: true,
            weightKg: true,
            baitType: true,
            baitColor: true,
            countedForStats: true,
            createdAt: true,
        },
    });
    const hasRating = await prisma.spotRating.findFirst({
        where: { userId, spotId: session.spotId },
        select: { id: true },
    });
    const shouldPrompt = daysBefore < 3 && daysAfter >= 3 && !hasRating;
    res.json({
        session: {
            id: session.id,
            method: session.method,
            startedAt: session.startedAt,
            endedAt: ended.endedAt,
            shared: ended.shared,
            spot: session.spot,
        },
        catches,
        xpGained: Math.max(0, (xpAfter?.xp ?? 0) - (xpBefore?.xp ?? 0)),
        rewardPrompt: shouldPrompt ? { spotId: session.spotId, spotName: session.spot.name } : null,
    });
}));
