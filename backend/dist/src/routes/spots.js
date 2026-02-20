import { Router } from 'express';
import { z } from 'zod';
import { Prisma } from '@prisma/client';
import { randomUUID } from 'node:crypto';
import { prisma } from '../prisma.js';
import { requireAuth } from '../middleware/requireAuth.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { appConfig } from '../appConfig.js';
import { normalizeNameKeySearch } from '../services/nameKeySearch.js';
export const spotsRouter = Router();
function isLegacySpotRatingColumnError(error) {
    return (error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2022' &&
        (error.meta?.['modelName'] === 'SpotRating' ||
            String(error.meta?.['column'] ?? '').includes('SpotRating.')));
}
function isMissingSpotRatingVoteTableError(error) {
    return (error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2021' &&
        String(error.meta?.['table'] ?? '').includes('SpotRatingVote'));
}
function isMissingTableError(error, tableNamePart) {
    return (error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2021' &&
        String(error.meta?.['table'] ?? '').includes(tableNamePart));
}
function toLegacyRatingValue(rating) {
    const total = rating.cleanliness +
        rating.bites +
        rating.fishCondition +
        rating.access +
        rating.quiet +
        rating.fishingSpots;
    return Math.max(1, Math.min(5, Math.round(total / 6)));
}
spotsRouter.get('/', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const spots = await prisma.fishingSpot.findMany({
        where: { ownerId: userId },
        orderBy: { createdAt: 'desc' },
        select: { id: true, name: true, lat: true, lng: true, region: true, isPrivate: true },
    });
    res.json(spots);
}));
// Special private spot for personal catches without selecting a water.
spotsRouter.post('/private', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        lat: z.number().min(-90).max(90).optional(),
        lng: z.number().min(-180).max(180).optional(),
    })
        .parse(req.body ?? {});
    const name = 'Prywatne wpisy';
    const nameKey = '__private__';
    const nameKeySearch = '__private__';
    const lat = body.lat ?? 52.2297;
    const lng = body.lng ?? 21.0122;
    const spot = await prisma.fishingSpot.upsert({
        where: { ownerId_nameKey: { ownerId: userId, nameKey } },
        update: { name, lat, lng, isPrivate: true, nameKeySearch },
        create: { ownerId: userId, name, nameKey, nameKeySearch, lat, lng, isPrivate: true },
        select: { id: true, name: true, lat: true, lng: true, region: true, isPrivate: true },
    });
    res.status(201).json(spot);
}));
spotsRouter.get('/:id', requireAuth, asyncHandler(async (req, res) => {
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const userId = req.auth.userId;
    const query = z
        .object({
        postsLimit: z.coerce.number().min(1).max(50).default(12),
        postsDays: z.coerce.number().min(1).max(30).default(7),
    })
        .parse(req.query);
    const spot = await prisma.fishingSpot.findUnique({
        where: { id },
        select: { id: true, name: true, lat: true, lng: true, region: true },
    });
    if (!spot)
        return res.status(404).json({ error: 'Spot not found' });
    const owner = await prisma.fishingSpot.findFirst({
        where: { id, ownerId: userId },
        select: { id: true },
    });
    if (!owner)
        return res.status(403).json({ error: 'Forbidden' });
    let ratingAvg = {
        cleanliness: null,
        bites: null,
        fishCondition: null,
        access: null,
        quiet: null,
        fishingSpots: null,
    };
    let ratingCount = 0;
    let myRating = null;
    let reviews = [];
    let votes = [];
    try {
        const ratingAgg = await prisma.spotRating.aggregate({
            where: { spotId: id },
            _avg: {
                cleanliness: true,
                bites: true,
                fishCondition: true,
                access: true,
                quiet: true,
                fishingSpots: true,
            },
            _count: { _all: true },
        });
        ratingAvg = {
            cleanliness: ratingAgg._avg.cleanliness ?? null,
            bites: ratingAgg._avg.bites ?? null,
            fishCondition: ratingAgg._avg.fishCondition ?? null,
            access: ratingAgg._avg.access ?? null,
            quiet: ratingAgg._avg.quiet ?? null,
            fishingSpots: ratingAgg._avg.fishingSpots ?? null,
        };
        ratingCount = ratingAgg._count._all;
        myRating = await prisma.spotRating.findFirst({
            where: { spotId: id, userId },
            select: {
                cleanliness: true,
                bites: true,
                fishCondition: true,
                access: true,
                quiet: true,
                fishingSpots: true,
            },
        });
        reviews = await prisma.spotRating.findMany({
            where: { spotId: id },
            orderBy: { updatedAt: 'desc' },
            take: 50,
            select: {
                id: true,
                cleanliness: true,
                bites: true,
                fishCondition: true,
                access: true,
                quiet: true,
                fishingSpots: true,
                updatedAt: true,
                user: { select: { username: true } },
            },
        });
        const reviewIds = reviews.map((r) => r.id);
        votes = reviewIds.length
            ? await prisma.spotRatingVote.findMany({
                where: { ratingId: { in: reviewIds } },
                select: { ratingId: true, helpful: true, userId: true },
            })
            : [];
    }
    catch (error) {
        if (!isLegacySpotRatingColumnError(error) &&
            !isMissingSpotRatingVoteTableError(error)) {
            throw error;
        }
        const legacyAggRows = await prisma.$queryRaw `
      SELECT AVG("rating")::double precision AS "avg", COUNT(*)::bigint AS "count"
      FROM "SpotRating"
      WHERE "spotId" = ${id}
    `;
        const legacyAvg = legacyAggRows[0]?.avg ?? null;
        const legacyCount = Number(legacyAggRows[0]?.count ?? 0n);
        ratingAvg = {
            cleanliness: legacyAvg,
            bites: legacyAvg,
            fishCondition: legacyAvg,
            access: legacyAvg,
            quiet: legacyAvg,
            fishingSpots: legacyAvg,
        };
        ratingCount = legacyCount;
        const myRows = await prisma.$queryRaw `
      SELECT "rating"
      FROM "SpotRating"
      WHERE "spotId" = ${id} AND "userId" = ${userId}
      LIMIT 1
    `;
        if (myRows.length > 0) {
            const value = myRows[0].rating;
            myRating = {
                cleanliness: value,
                bites: value,
                fishCondition: value,
                access: value,
                quiet: value,
                fishingSpots: value,
            };
        }
        const legacyReviews = await prisma.$queryRaw `
      SELECT sr."id", sr."rating", sr."updatedAt", u."username"
      FROM "SpotRating" sr
      JOIN "User" u ON u."id" = sr."userId"
      WHERE sr."spotId" = ${id}
      ORDER BY sr."updatedAt" DESC
      LIMIT 50
    `;
        reviews = legacyReviews.map((r) => ({
            id: r.id,
            cleanliness: r.rating,
            bites: r.rating,
            fishCondition: r.rating,
            access: r.rating,
            quiet: r.rating,
            fishingSpots: r.rating,
            updatedAt: r.updatedAt,
            user: { username: r.username },
        }));
        votes = [];
    }
    const since2d = new Date(Date.now() - 1000 * 60 * 60 * 24 * query.postsDays);
    const posts = await prisma.feedPost.findMany({
        where: { spotId: id, createdAt: { gte: since2d } },
        orderBy: { createdAt: 'desc' },
        take: query.postsLimit,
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
    const votesByRating = new Map();
    for (const v of votes) {
        const curr = votesByRating.get(v.ratingId) ?? {
            helpful: 0,
            notHelpful: 0,
            myVote: null,
        };
        if (v.helpful)
            curr.helpful += 1;
        else
            curr.notHelpful += 1;
        if (v.userId === userId)
            curr.myVote = v.helpful;
        votesByRating.set(v.ratingId, curr);
    }
    res.json({
        spot,
        stats: { topFish, topBaits },
        rating: {
            avg: ratingAvg,
            count: ratingCount,
            myRating: myRating ?? null,
        },
        reviews: reviews.map((r) => {
            const v = votesByRating.get(r.id) ?? {
                helpful: 0,
                notHelpful: 0,
                myVote: null,
            };
            return {
                id: r.id,
                username: r.user.username,
                updatedAt: r.updatedAt,
                cleanliness: r.cleanliness,
                bites: r.bites,
                fishCondition: r.fishCondition,
                access: r.access,
                quiet: r.quiet,
                fishingSpots: r.fishingSpots,
                helpful: v.helpful,
                notHelpful: v.notHelpful,
                myVote: v.myVote,
            };
        }),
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
}));
spotsRouter.put('/:id/rating', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const { id } = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z
        .object({
        cleanliness: z.number().int().min(1).max(5),
        bites: z.number().int().min(1).max(5),
        fishCondition: z.number().int().min(1).max(5),
        access: z.number().int().min(1).max(5),
        quiet: z.number().int().min(1).max(5),
        fishingSpots: z.number().int().min(1).max(5),
    })
        .parse(req.body);
    let avg = {
        cleanliness: null,
        bites: null,
        fishCondition: null,
        access: null,
        quiet: null,
        fishingSpots: null,
    };
    let count = 0;
    try {
        const existing = await prisma.spotRating.findFirst({
            where: { userId, spotId: id },
            select: { id: true },
        });
        await prisma.$transaction(async (tx) => {
            await tx.spotRating.upsert({
                where: { userId_spotId: { userId, spotId: id } },
                update: { ...body },
                create: { userId, spotId: id, ...body },
            });
            if (!existing) {
                await tx.user.update({
                    where: { id: userId },
                    data: { xp: { increment: appConfig.xp.spotRating } },
                });
            }
        });
        const ratingAgg = await prisma.spotRating.aggregate({
            where: { spotId: id },
            _avg: {
                cleanliness: true,
                bites: true,
                fishCondition: true,
                access: true,
                quiet: true,
                fishingSpots: true,
            },
            _count: { _all: true },
        });
        avg = {
            cleanliness: ratingAgg._avg.cleanliness ?? null,
            bites: ratingAgg._avg.bites ?? null,
            fishCondition: ratingAgg._avg.fishCondition ?? null,
            access: ratingAgg._avg.access ?? null,
            quiet: ratingAgg._avg.quiet ?? null,
            fishingSpots: ratingAgg._avg.fishingSpots ?? null,
        };
        count = ratingAgg._count._all;
    }
    catch (error) {
        if (!isLegacySpotRatingColumnError(error)) {
            throw error;
        }
        const now = new Date();
        const legacyRating = toLegacyRatingValue(body);
        const existingRows = await prisma.$queryRaw `
      SELECT "id"
      FROM "SpotRating"
      WHERE "userId" = ${userId} AND "spotId" = ${id}
      LIMIT 1
    `;
        const existedBefore = existingRows.length > 0;
        await prisma.$transaction(async (tx) => {
            if (existedBefore) {
                await tx.$executeRaw `
          UPDATE "SpotRating"
          SET "rating" = ${legacyRating}, "updatedAt" = ${now}
          WHERE "userId" = ${userId} AND "spotId" = ${id}
        `;
            }
            else {
                await tx.$executeRaw `
          INSERT INTO "SpotRating" ("id", "userId", "spotId", "rating", "updatedAt")
          VALUES (${randomUUID()}, ${userId}, ${id}, ${legacyRating}, ${now})
        `;
                await tx.user.update({
                    where: { id: userId },
                    data: { xp: { increment: appConfig.xp.spotRating } },
                });
            }
        });
        const legacyAggRows = await prisma.$queryRaw `
      SELECT AVG("rating")::double precision AS "avg", COUNT(*)::bigint AS "count"
      FROM "SpotRating"
      WHERE "spotId" = ${id}
    `;
        const legacyAvg = legacyAggRows[0]?.avg ?? null;
        count = Number(legacyAggRows[0]?.count ?? 0n);
        avg = {
            cleanliness: legacyAvg,
            bites: legacyAvg,
            fishCondition: legacyAvg,
            access: legacyAvg,
            quiet: legacyAvg,
            fishingSpots: legacyAvg,
        };
    }
    res.json({
        avg,
        count,
        myRating: body,
    });
}));
spotsRouter.post('/:id/reviews/:reviewId/vote', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const params = z
        .object({ id: z.string().min(1), reviewId: z.string().min(1) })
        .parse(req.params);
    const body = z.object({ helpful: z.boolean() }).parse(req.body);
    const review = await prisma.spotRating.findUnique({
        where: { id: params.reviewId },
        select: { id: true, userId: true, spotId: true },
    });
    if (!review || review.spotId !== params.id) {
        return res.status(404).json({ error: 'Review not found' });
    }
    if (review.userId === userId) {
        return res.status(400).json({ error: 'Cannot vote own review' });
    }
    let helpful = 0;
    let notHelpful = 0;
    try {
        await prisma.spotRatingVote.upsert({
            where: { ratingId_userId: { ratingId: params.reviewId, userId } },
            update: { helpful: body.helpful },
            create: { ratingId: params.reviewId, userId, helpful: body.helpful },
        });
        [helpful, notHelpful] = await Promise.all([
            prisma.spotRatingVote.count({ where: { ratingId: params.reviewId, helpful: true } }),
            prisma.spotRatingVote.count({ where: { ratingId: params.reviewId, helpful: false } }),
        ]);
    }
    catch (error) {
        if (!isMissingSpotRatingVoteTableError(error)) {
            throw error;
        }
        return res.status(409).json({ error: 'Review votes unavailable on current database schema' });
    }
    res.json({ helpful, notHelpful, myVote: body.helpful });
}));
spotsRouter.post('/:id/reviews/:reviewId/comments', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const params = z
        .object({ id: z.string().min(1), reviewId: z.string().min(1) })
        .parse(req.params);
    const body = z
        .object({
        text: z.string().trim().min(3).max(500),
    })
        .parse(req.body);
    const review = await prisma.spotRating.findUnique({
        where: { id: params.reviewId },
        select: { id: true, spotId: true },
    });
    if (!review || review.spotId !== params.id) {
        return res.status(404).json({ error: 'Review not found' });
    }
    try {
        const comment = await prisma.spotRatingComment.create({
            data: {
                ratingId: params.reviewId,
                userId,
                text: body.text,
            },
            select: {
                id: true,
                ratingId: true,
                text: true,
                createdAt: true,
                user: { select: { username: true } },
            },
        });
        res.status(201).json({
            id: comment.id,
            reviewId: comment.ratingId,
            text: comment.text,
            createdAt: comment.createdAt,
            username: comment.user.username,
        });
    }
    catch (error) {
        if (!isMissingTableError(error, 'SpotRatingComment')) {
            throw error;
        }
        res.status(409).json({ error: 'Review comments unavailable on current database schema' });
    }
}));
spotsRouter.post('/:id/tips', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const params = z.object({ id: z.string().min(1) }).parse(req.params);
    const body = z
        .object({
        text: z.string().trim().min(3).max(600),
    })
        .parse(req.body);
    try {
        const tip = await prisma.spotTip.create({
            data: { spotId: params.id, userId, text: body.text },
            select: {
                id: true,
                spotId: true,
                text: true,
                createdAt: true,
                updatedAt: true,
                user: { select: { username: true } },
            },
        });
        res.status(201).json({
            id: tip.id,
            spotId: tip.spotId,
            text: tip.text,
            createdAt: tip.createdAt,
            updatedAt: tip.updatedAt,
            username: tip.user.username,
            helpful: 0,
            notHelpful: 0,
            myVote: null,
        });
    }
    catch (error) {
        if (!isMissingTableError(error, 'SpotTip')) {
            throw error;
        }
        res.status(409).json({ error: 'Tips unavailable on current database schema' });
    }
}));
spotsRouter.post('/:id/tips/:tipId/vote', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const params = z
        .object({ id: z.string().min(1), tipId: z.string().min(1) })
        .parse(req.params);
    const body = z.object({ helpful: z.boolean() }).parse(req.body);
    try {
        const tip = await prisma.spotTip.findUnique({
            where: { id: params.tipId },
            select: { id: true, userId: true, spotId: true },
        });
        if (!tip || tip.spotId !== params.id) {
            return res.status(404).json({ error: 'Tip not found' });
        }
        if (tip.userId === userId) {
            return res.status(400).json({ error: 'Cannot vote own tip' });
        }
        await prisma.spotTipVote.upsert({
            where: { tipId_userId: { tipId: params.tipId, userId } },
            update: { helpful: body.helpful },
            create: { tipId: params.tipId, userId, helpful: body.helpful },
        });
        const [helpful, notHelpful] = await Promise.all([
            prisma.spotTipVote.count({ where: { tipId: params.tipId, helpful: true } }),
            prisma.spotTipVote.count({ where: { tipId: params.tipId, helpful: false } }),
        ]);
        res.json({ helpful, notHelpful, myVote: body.helpful });
    }
    catch (error) {
        if (!isMissingTableError(error, 'SpotTip') &&
            !isMissingTableError(error, 'SpotTipVote')) {
            throw error;
        }
        res.status(409).json({ error: 'Tip votes unavailable on current database schema' });
    }
}));
spotsRouter.post('/', requireAuth, asyncHandler(async (req, res) => {
    const userId = req.auth.userId;
    const body = z
        .object({
        name: z.string().min(3).max(80),
        lat: z.number().min(-90).max(90),
        lng: z.number().min(-180).max(180),
        region: z.string().min(2).max(60).optional(),
        isPrivate: z.boolean().optional().default(false),
    })
        .parse(req.body);
    const nameKey = body.name.trim().replace(/\s+/g, ' ').toLowerCase();
    const nameKeySearch = normalizeNameKeySearch(nameKey);
    const spot = await prisma.fishingSpot.create({
        data: {
            ownerId: userId,
            name: body.name.trim().replace(/\s+/g, ' '),
            nameKey,
            nameKeySearch,
            lat: body.lat,
            lng: body.lng,
            region: body.region,
            isPrivate: body.isPrivate,
        },
        select: { id: true, name: true, lat: true, lng: true, region: true, isPrivate: true },
    });
    res.status(201).json(spot);
}));
