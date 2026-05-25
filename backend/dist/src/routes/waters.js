import { Router } from 'express';
import { z } from 'zod';
import { Prisma } from '@prisma/client';
import { prisma } from '../prisma.js';
import { appConfig } from '../appConfig.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { normalizeNameKeySearch } from '../services/nameKeySearch.js';
import { optionalAuth } from '../middleware/optionalAuth.js';
export const watersRouter = Router();
function isLegacySpotRatingColumnError(error) {
    return (error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2022' &&
        (error.meta?.['modelName'] === 'SpotRating' ||
            String(error.meta?.['column'] ?? '').includes('SpotRating.')));
}
function isMissingTableError(error, tableNamePart) {
    return (error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2021' &&
        String(error.meta?.['table'] ?? '').includes(tableNamePart));
}
const communityFishAllowlist = new Set([
    'szczupak',
    'szupak',
    'karp',
    'sum',
    'sandacz',
    'okon',
    'okoń',
    'leszcz',
    'lin',
]);
function normalizeFishForCommunity(value) {
    return value
        .trim()
        .toLowerCase()
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '');
}
const hydroNameQuery = z.object({
    q: z.string().max(80).optional(),
    limit: z.coerce.number().min(1).max(200).default(appConfig.waters.namesPageSize),
});
function normalizeNameKey(name) {
    return name.trim().replace(/\s+/g, ' ').toLowerCase();
}
function normalizeForSearch(value) {
    return value
        .trim()
        .replace(/\s+/g, ' ')
        .toLowerCase()
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '');
}
function matchScore(name, query) {
    const n = normalizeForSearch(name);
    const q = normalizeForSearch(query);
    if (!q)
        return 9;
    if (n === q)
        return 0;
    if (n.startsWith(q))
        return 1;
    const words = n.split(' ').filter(Boolean);
    if (words.some((w) => w.startsWith(q)))
        return 2;
    if (n.includes(q))
        return 3;
    return 9;
}
function typeRank(featureType) {
    switch (featureType) {
        case 'RIVER':
        case 'STREAM':
        case 'CANAL':
            return 1;
        case 'LAKE':
            return 2;
        case 'RESERVOIR':
            return 3;
        case 'POND':
            return 4;
        default:
            return 9;
    }
}
function isUsefulHydroName(name) {
    const normalized = name.trim().replace(/\s+/g, ' ');
    if (normalized.length < 3)
        return false;
    const lower = normalized.toLowerCase();
    if (lower === 'bez nazwy' || lower === 'unnamed')
        return false;
    if (/^[\d\W_]+$/.test(normalized))
        return false;
    return true;
}
watersRouter.get('/names', asyncHandler(async (req, res) => {
    const query = hydroNameQuery.parse(req.query);
    const q = (query.q ?? '').trim();
    const where = {
        name: { not: null },
    };
    if (q.length >= 2) {
        where.name.contains = q;
        where.name.mode = 'insensitive';
    }
    const rows = await prisma.hydroFeature.findMany({
        where,
        select: {
            id: true,
            name: true,
            featureType: true,
            centroidLat: true,
            centroidLng: true,
        },
        take: Math.min(1200, query.limit * 12),
    });
    const grouped = new Map();
    for (const row of rows) {
        const name = (row.name ?? '').trim().replace(/\s+/g, ' ');
        if (!isUsefulHydroName(name))
            continue;
        const nameKey = normalizeNameKeySearch(normalizeNameKey(name));
        const key = `${nameKey}__${row.featureType}`;
        const entry = grouped.get(key);
        if (!entry) {
            grouped.set(key, {
                name,
                nameKey,
                featureType: row.featureType,
                count: 1,
                centroidLatTotal: row.centroidLat,
                centroidLngTotal: row.centroidLng,
                hydroFeatureIds: [row.id],
                rank: typeRank(row.featureType),
            });
        }
        else {
            entry.count += 1;
            entry.centroidLatTotal += row.centroidLat;
            entry.centroidLngTotal += row.centroidLng;
            entry.hydroFeatureIds.push(row.id);
        }
    }
    const items = Array.from(grouped.values())
        .map((entry) => ({
        name: entry.name,
        nameKey: entry.nameKey,
        featureType: entry.featureType,
        count: entry.count,
        centroidLat: entry.centroidLatTotal / entry.count,
        centroidLng: entry.centroidLngTotal / entry.count,
        rank: entry.rank,
        hydroFeatureId: entry.hydroFeatureIds.length === 1 ? entry.hydroFeatureIds[0] : null,
    }))
        .sort((a, b) => {
        if (q.length >= 2) {
            const sa = matchScore(a.name, q);
            const sb = matchScore(b.name, q);
            if (sa !== sb)
                return sa - sb;
        }
        if (a.rank !== b.rank)
            return a.rank - b.rank;
        return a.name.length - b.name.length;
    })
        .slice(0, query.limit)
        .map(({ rank, ...rest }) => rest);
    res.json({ items });
}));
watersRouter.get('/', asyncHandler(async (req, res) => {
    const query = z
        .object({
        minLat: z.coerce.number().optional(),
        minLng: z.coerce.number().optional(),
        maxLat: z.coerce.number().optional(),
        maxLng: z.coerce.number().optional(),
        limit: z.coerce.number().min(1).max(2000).default(500),
        namedOnly: z
            .string()
            .optional()
            .transform((v) => v !== 'false')
            .default('true'),
    })
        .parse(req.query);
    const where = {};
    if (query.namedOnly)
        where.name = { not: null };
    if (query.minLat != null &&
        query.minLng != null &&
        query.maxLat != null &&
        query.maxLng != null) {
        where.lat = { gte: query.minLat, lte: query.maxLat };
        where.lng = { gte: query.minLng, lte: query.maxLng };
    }
    const waters = await prisma.waterBody.findMany({
        where,
        take: query.limit,
        select: {
            id: true,
            osmType: true,
            osmId: true,
            name: true,
            waterType: true,
            lat: true,
            lng: true,
        },
    });
    res.json(waters);
}));
watersRouter.get('/geom', asyncHandler(async (req, res) => {
    const query = z
        .object({
        minLat: z.coerce.number().min(-90).max(90),
        minLng: z.coerce.number().min(-180).max(180),
        maxLat: z.coerce.number().min(-90).max(90),
        maxLng: z.coerce.number().min(-180).max(180),
        zoom: z.coerce.number().min(0).max(24).default(10),
        limit: z.coerce.number().min(1).max(1500).default(450),
        names: z
            .string()
            .optional()
            .transform((v) => (v ?? '')
            .split('|')
            .map((s) => s.trim())
            .filter(Boolean)
            .slice(0, 25)),
        namedOnly: z
            .string()
            .optional()
            .transform((v) => v !== 'false')
            .default('true'),
    })
        .parse(req.query);
    if (query.zoom < 8) {
        res.json({ items: [] });
        return;
    }
    if (query.names.length > 0) {
        // If filtering by names, only return matching features.
        query.namedOnly = true;
    }
    const items = await prisma.hydroFeature.findMany({
        where: {
            bboxMinLat: { lte: query.maxLat },
            bboxMaxLat: { gte: query.minLat },
            bboxMinLng: { lte: query.maxLng },
            bboxMaxLng: { gte: query.minLng },
            ...(query.namedOnly ? { name: { not: null } } : {}),
            ...(query.names.length > 0 ? { name: { in: query.names } } : {}),
        },
        take: query.limit,
        select: {
            id: true,
            name: true,
            featureType: true,
            geometryKind: true,
            centroidLat: true,
            centroidLng: true,
            geom: true,
            geomLow: true,
        },
        orderBy: [{ featureType: 'asc' }, { name: 'asc' }],
    });
    const useLow = query.zoom < 11;
    res.json({
        items: items.map((it) => ({
            id: it.id,
            name: it.name,
            featureType: it.featureType,
            geometryKind: it.geometryKind,
            centroidLat: it.centroidLat,
            centroidLng: it.centroidLng,
            geometry: (useLow ? it.geomLow : null) ?? it.geom,
        })),
    });
}));
watersRouter.get('/near', asyncHandler(async (req, res) => {
    const query = z
        .object({
        lat: z.coerce.number().min(-90).max(90),
        lng: z.coerce.number().min(-180).max(180),
        radiusKm: z.coerce.number().min(0.1).max(200).default(10),
        limit: z.coerce.number().min(1).max(500).default(100),
        namedOnly: z
            .string()
            .optional()
            .transform((v) => v !== 'false')
            .default('true'),
    })
        .parse(req.query);
    // Rough bounding box around (lat,lng).
    const dLat = query.radiusKm / 111.0;
    const cosLat = Math.max(0.2, Math.abs(Math.cos((query.lat * Math.PI) / 180)));
    const dLng = query.radiusKm / (111.0 * cosLat);
    const where = {
        lat: { gte: query.lat - dLat, lte: query.lat + dLat },
        lng: { gte: query.lng - dLng, lte: query.lng + dLng },
    };
    if (query.namedOnly)
        where.name = { not: null };
    const waters = await prisma.waterBody.findMany({
        where,
        take: query.limit,
        select: {
            id: true,
            osmType: true,
            osmId: true,
            name: true,
            waterType: true,
            lat: true,
            lng: true,
        },
    });
    res.json(waters);
}));
watersRouter.get('/community', optionalAuth, asyncHandler(async (req, res) => {
    const userId = req.auth?.userId ?? null;
    const query = z
        .object({
        spotId: z.string().min(1).optional(),
        nameKey: z.string().min(1).max(200).optional(),
        hydroFeatureId: z.string().min(1).optional(),
        days: z.coerce.number().min(1).max(30).default(7),
        limit: z.coerce.number().min(1).max(200).default(60),
    })
        .parse(req.query);
    if (!query.spotId && !query.hydroFeatureId && !query.nameKey) {
        return res
            .status(400)
            .json({ error: 'Missing spotId, hydroFeatureId or nameKey' });
    }
    const nameKeySearch = query.nameKey ? normalizeNameKeySearch(query.nameKey) : null;
    const since = new Date(Date.now() - 1000 * 60 * 60 * 24 * query.days);
    const since48h = new Date(Date.now() - 1000 * 60 * 60 * 48);
    let communityHydroFeatureId = query.hydroFeatureId ?? null;
    let communityNameKeySearch = nameKeySearch;
    let fallbackSpotId = query.spotId ?? null;
    if (query.spotId && !communityHydroFeatureId && !communityNameKeySearch) {
        const spot = await prisma.fishingSpot.findUnique({
            where: { id: query.spotId },
            select: { id: true, hydroFeatureId: true, nameKeySearch: true, name: true },
        });
        if (!spot)
            return res.status(404).json({ error: 'Spot not found' });
        communityHydroFeatureId = spot.hydroFeatureId ?? null;
        communityNameKeySearch =
            spot.nameKeySearch ?? normalizeNameKeySearch(spot.name);
        fallbackSpotId =
            communityHydroFeatureId || communityNameKeySearch ? null : spot.id;
    }
    const spotWhere = {
        isPrivate: false,
        ...(communityHydroFeatureId
            ? { hydroFeatureId: communityHydroFeatureId }
            : communityNameKeySearch
                ? { nameKeySearch: communityNameKeySearch }
                : fallbackSpotId
                    ? { id: fallbackSpotId }
                    : {}),
    };
    const [postsRaw, anglers48hRows, fish7dCount, statsRows] = await Promise.all([
        prisma.feedPost.findMany({
            where: {
                createdAt: { gte: since },
                spot: spotWhere,
            },
            orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
            take: query.limit * 3,
            select: {
                id: true,
                fish: true,
                photoUrl: true,
                createdAt: true,
                userId: true,
                user: { select: { username: true } },
                spot: { select: { name: true, lat: true, lng: true, hydroFeatureId: true } },
                catch: { select: { baitType: true, baitColor: true } },
                _count: { select: { reports: true } },
            },
        }),
        prisma.feedPost.findMany({
            where: {
                createdAt: { gte: since48h },
                spot: spotWhere,
            },
            distinct: ['userId'],
            select: { userId: true },
        }),
        prisma.feedPost.count({
            where: {
                createdAt: { gte: since },
                spot: spotWhere,
            },
        }),
        prisma.catchEntry.findMany({
            where: {
                createdAt: { gte: since },
                publishStatus: 'PUBLISHED',
                spot: spotWhere,
            },
            take: 5000,
            select: {
                fish: true,
                baitType: true,
                baitColor: true,
            },
        }),
    ]);
    const filtered = postsRaw.filter((p) => (p._count?.reports ?? 0) < appConfig.feed.reportHideThreshold);
    const items = filtered.slice(0, query.limit);
    // Fish stats ("na co bierze") must come from counted community samples, not only from feed posts.
    const fishStats = {};
    const fishToBaits = new Map();
    const fishToColors = new Map();
    const fishToBaitColor = new Map();
    const fishToSamples = new Map();
    for (const row of statsRows) {
        const fish = row.fish.trim();
        if (!communityFishAllowlist.has(normalizeFishForCommunity(fish))) {
            continue;
        }
        const baitType = row.baitType?.trim() ?? '';
        const baitColor = row.baitColor?.trim() ?? '';
        if (baitType || baitColor) {
            fishToSamples.set(fish, (fishToSamples.get(fish) ?? 0) + 1);
        }
        if (baitType) {
            const map = fishToBaits.get(fish) ?? new Map();
            map.set(baitType, (map.get(baitType) ?? 0) + 1);
            fishToBaits.set(fish, map);
        }
        if (baitColor) {
            const map = fishToColors.get(fish) ?? new Map();
            map.set(baitColor, (map.get(baitColor) ?? 0) + 1);
            fishToColors.set(fish, map);
        }
        if (baitType) {
            const key = `${baitType}__${baitColor || ''}`;
            const map = fishToBaitColor.get(fish) ?? new Map();
            map.set(key, (map.get(key) ?? 0) + 1);
            fishToBaitColor.set(fish, map);
        }
    }
    for (const [fish, samples] of fishToSamples.entries()) {
        const baits = fishToBaits.get(fish) ?? new Map();
        const colors = fishToColors.get(fish) ?? new Map();
        const baitColorMap = fishToBaitColor.get(fish) ?? new Map();
        const topBait = Array.from(baits.entries()).sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;
        const topColor = Array.from(colors.entries()).sort((a, b) => b[1] - a[1])[0]?.[0] ??
            null;
        const topBaits = Array.from(baitColorMap.entries())
            .sort((a, b) => b[1] - a[1])
            .slice(0, 5)
            .map(([key, votes]) => {
            const splitAt = key.indexOf('__');
            const bait = splitAt >= 0 ? key.slice(0, splitAt) : key;
            const color = splitAt >= 0 ? key.slice(splitAt + 2) : '';
            return {
                bait,
                color: color.trim().length === 0 ? null : color,
                votes,
            };
        });
        fishStats[fish] = { topBait, topColor, samples, topBaits };
    }
    let ratingAgg = {
        _avg: {
            cleanliness: null,
            bites: null,
            fishCondition: null,
            access: null,
            quiet: null,
            fishingSpots: null,
        },
        _count: { _all: 0 },
    };
    let reviewsRaw = [];
    let voteRows = [];
    let reviewCommentsRows = [];
    let tipsRaw = [];
    let tipVoteRows = [];
    try {
        ratingAgg = await prisma.spotRating.aggregate({
            where: { spot: spotWhere },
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
        reviewsRaw = await prisma.spotRating.findMany({
            where: { spot: spotWhere },
            orderBy: { createdAt: 'desc' },
            take: 25,
            select: {
                id: true,
                spotId: true,
                createdAt: true,
                user: { select: { username: true } },
                cleanliness: true,
                bites: true,
                fishCondition: true,
                access: true,
                quiet: true,
                fishingSpots: true,
            },
        });
        voteRows =
            reviewsRaw.length > 0
                ? await prisma.spotRatingVote.findMany({
                    where: { ratingId: { in: reviewsRaw.map((r) => r.id) } },
                    select: { ratingId: true, helpful: true, userId: true },
                })
                : [];
        reviewCommentsRows =
            reviewsRaw.length > 0
                ? await prisma.spotRatingComment.findMany({
                    where: { ratingId: { in: reviewsRaw.map((r) => r.id) } },
                    orderBy: { createdAt: 'asc' },
                    take: 400,
                    select: {
                        id: true,
                        ratingId: true,
                        text: true,
                        createdAt: true,
                        user: { select: { username: true } },
                    },
                })
                : [];
        tipsRaw = await prisma.spotTip.findMany({
            where: { spot: spotWhere },
            orderBy: { createdAt: 'desc' },
            take: 100,
            select: {
                id: true,
                spotId: true,
                text: true,
                createdAt: true,
                updatedAt: true,
                user: { select: { username: true } },
            },
        });
        tipVoteRows =
            tipsRaw.length > 0
                ? await prisma.spotTipVote.findMany({
                    where: { tipId: { in: tipsRaw.map((t) => t.id) } },
                    select: { tipId: true, helpful: true, userId: true },
                })
                : [];
    }
    catch (error) {
        if (!isLegacySpotRatingColumnError(error) &&
            !isMissingTableError(error, 'SpotRatingVote') &&
            !isMissingTableError(error, 'SpotRatingComment') &&
            !isMissingTableError(error, 'SpotTip') &&
            !isMissingTableError(error, 'SpotTipVote')) {
            throw error;
        }
        // Old DB schema without categorized SpotRating columns: keep community feed online.
        // eslint-disable-next-line no-console
        console.warn('[waters/community] Community schema missing columns/tables; returning partial response.');
    }
    const votesById = new Map();
    for (const v of voteRows) {
        const curr = votesById.get(v.ratingId) ?? {
            helpful: 0,
            notHelpful: 0,
            myVote: null,
        };
        if (v.helpful) {
            curr.helpful += 1;
        }
        else {
            curr.notHelpful += 1;
        }
        if (userId != null && v.userId === userId) {
            curr.myVote = v.helpful;
        }
        votesById.set(v.ratingId, curr);
    }
    const commentsByReviewId = new Map();
    for (const c of reviewCommentsRows) {
        const curr = commentsByReviewId.get(c.ratingId) ?? [];
        curr.push({
            id: c.id,
            username: c.user.username,
            text: c.text,
            createdAt: c.createdAt,
        });
        commentsByReviewId.set(c.ratingId, curr);
    }
    const tipVotesById = new Map();
    for (const v of tipVoteRows) {
        const curr = tipVotesById.get(v.tipId) ?? {
            helpful: 0,
            notHelpful: 0,
            myVote: null,
        };
        if (v.helpful) {
            curr.helpful += 1;
        }
        else {
            curr.notHelpful += 1;
        }
        if (userId != null && v.userId === userId) {
            curr.myVote = v.helpful;
        }
        tipVotesById.set(v.tipId, curr);
    }
    res.json({
        nameKey: communityNameKeySearch ?? '',
        hydroFeatureId: communityHydroFeatureId ?? null,
        spotId: query.spotId ?? null,
        days: query.days,
        anglers48h: anglers48hRows.length,
        fish7d: fish7dCount,
        items: items.map((p) => ({
            id: p.id,
            fish: p.fish,
            photoUrl: p.photoUrl,
            createdAt: p.createdAt,
            username: p.user.username,
            spotName: p.spot.name,
            hydroFeatureId: p.spot.hydroFeatureId ?? null,
            lat: p.spot.lat,
            lng: p.spot.lng,
            baitType: p.catch?.baitType ?? null,
            baitColor: p.catch?.baitColor ?? null,
        })),
        fishStats,
        rating: {
            avg: {
                cleanliness: ratingAgg._avg.cleanliness ?? null,
                bites: ratingAgg._avg.bites ?? null,
                fishCondition: ratingAgg._avg.fishCondition ?? null,
                access: ratingAgg._avg.access ?? null,
                quiet: ratingAgg._avg.quiet ?? null,
                fishingSpots: ratingAgg._avg.fishingSpots ?? null,
            },
            count: ratingAgg._count._all,
        },
        reviews: reviewsRaw
            .map((r) => {
            const votes = votesById.get(r.id) ?? {
                helpful: 0,
                notHelpful: 0,
                myVote: null,
            };
            const comments = commentsByReviewId.get(r.id) ?? [];
            return {
                id: r.id,
                spotId: r.spotId,
                createdAt: r.createdAt,
                username: r.user.username,
                values: {
                    cleanliness: r.cleanliness,
                    bites: r.bites,
                    fishCondition: r.fishCondition,
                    access: r.access,
                    quiet: r.quiet,
                    fishingSpots: r.fishingSpots,
                },
                helpful: votes.helpful,
                notHelpful: votes.notHelpful,
                myVote: votes.myVote,
                comments,
            };
        })
            .sort((a, b) => {
            if (b.helpful !== a.helpful)
                return b.helpful - a.helpful;
            if (a.notHelpful !== b.notHelpful)
                return a.notHelpful - b.notHelpful;
            return b.createdAt.getTime() - a.createdAt.getTime();
        }),
        tips: tipsRaw
            .map((tip) => {
            const votes = tipVotesById.get(tip.id) ?? {
                helpful: 0,
                notHelpful: 0,
                myVote: null,
            };
            return {
                id: tip.id,
                spotId: tip.spotId,
                username: tip.user.username,
                text: tip.text,
                createdAt: tip.createdAt,
                updatedAt: tip.updatedAt,
                helpful: votes.helpful,
                notHelpful: votes.notHelpful,
                myVote: votes.myVote,
            };
        })
            .sort((a, b) => {
            if (b.helpful !== a.helpful)
                return b.helpful - a.helpful;
            if (a.notHelpful !== b.notHelpful)
                return a.notHelpful - b.notHelpful;
            return b.createdAt.getTime() - a.createdAt.getTime();
        }),
    });
}));
