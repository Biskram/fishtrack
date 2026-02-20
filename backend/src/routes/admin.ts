import { Router } from 'express';
import { z } from 'zod';

import { prisma } from '../prisma.js';
import { requireAuth } from '../middleware/requireAuth.js';
import { requireAdmin } from '../middleware/requireAdmin.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const adminRouter = Router();

adminRouter.use(requireAuth, requireAdmin);

adminRouter.get(
  '/overview',
  asyncHandler(async (_req, res) => {
    const [users, spots, posts, reports, comments24h, catches24h] =
      await Promise.all([
        prisma.user.count(),
        prisma.fishingSpot.count(),
        prisma.feedPost.count(),
        prisma.feedPostReport.count(),
        prisma.comment.count({
          where: { createdAt: { gte: new Date(Date.now() - 24 * 60 * 60 * 1000) } },
        }),
        prisma.catchEntry.count({
          where: { createdAt: { gte: new Date(Date.now() - 24 * 60 * 60 * 1000) } },
        }),
      ]);

    res.json({
      users,
      spots,
      posts,
      reports,
      comments24h,
      catches24h,
    });
  }),
);

adminRouter.get(
  '/reports',
  asyncHandler(async (req, res) => {
    const query = z
      .object({
        limit: z.coerce.number().min(1).max(200).default(80),
      })
      .parse(req.query);

    const reports = await prisma.feedPostReport.findMany({
      orderBy: { createdAt: 'desc' },
      take: 2000,
      select: {
        postId: true,
        reason: true,
        createdAt: true,
        user: { select: { id: true, email: true, username: true } },
        post: {
          select: {
            id: true,
            fish: true,
            photoUrl: true,
            createdAt: true,
            user: { select: { id: true, email: true, username: true } },
            spot: { select: { id: true, name: true, region: true } },
            _count: { select: { likes: true, comments: true, reports: true } },
          },
        },
      },
    });

    const grouped = new Map<
      string,
      {
        postId: string;
        postFish: string;
        postPhotoUrl: string;
        postCreatedAt: Date;
        postAuthor: { id: string; email: string; username: string };
        spot: { id: string; name: string; region: string | null };
        likes: number;
        comments: number;
        reportsCount: number;
        latestReportAt: Date;
        reasons: string[];
        reporters: Array<{ id: string; email: string; username: string }>;
      }
    >();

    for (const row of reports) {
      const post = row.post;
      if (!post) continue;
      const current = grouped.get(row.postId) ?? {
        postId: row.postId,
        postFish: post.fish,
        postPhotoUrl: post.photoUrl,
        postCreatedAt: post.createdAt,
        postAuthor: {
          id: post.user.id,
          email: post.user.email,
          username: post.user.username,
        },
        spot: {
          id: post.spot.id,
          name: post.spot.name,
          region: post.spot.region,
        },
        likes: post._count.likes,
        comments: post._count.comments,
        reportsCount: 0,
        latestReportAt: row.createdAt,
        reasons: [],
        reporters: [],
      };

      current.reportsCount += 1;
      if (row.createdAt > current.latestReportAt) {
        current.latestReportAt = row.createdAt;
      }
      if (row.reason && !current.reasons.includes(row.reason)) {
        current.reasons.push(row.reason);
      }
      if (!current.reporters.some((u) => u.id === row.user.id)) {
        current.reporters.push({
          id: row.user.id,
          email: row.user.email,
          username: row.user.username,
        });
      }

      grouped.set(row.postId, current);
    }

    const items = Array.from(grouped.values())
      .sort((a, b) => {
        if (b.reportsCount !== a.reportsCount) return b.reportsCount - a.reportsCount;
        return b.latestReportAt.getTime() - a.latestReportAt.getTime();
      })
      .slice(0, query.limit);

    res.json({ items });
  }),
);

adminRouter.post(
  '/reports/:postId/dismiss',
  asyncHandler(async (req, res) => {
    const { postId } = z.object({ postId: z.string().min(1) }).parse(req.params);
    const result = await prisma.feedPostReport.deleteMany({ where: { postId } });
    res.json({ ok: true, deletedReports: result.count });
  }),
);

adminRouter.delete(
  '/posts/:postId',
  asyncHandler(async (req, res) => {
    const { postId } = z.object({ postId: z.string().min(1) }).parse(req.params);
    await prisma.feedPost.delete({ where: { id: postId } });
    res.json({ ok: true });
  }),
);

adminRouter.get(
  '/users',
  asyncHandler(async (req, res) => {
    const query = z
      .object({
        q: z.string().max(80).optional(),
        limit: z.coerce.number().min(1).max(200).default(80),
      })
      .parse(req.query);

    const q = query.q?.trim() ?? '';
    const users = await prisma.user.findMany({
      where: q
        ? {
            OR: [
              { email: { contains: q, mode: 'insensitive' } },
              { username: { contains: q, mode: 'insensitive' } },
            ],
          }
        : undefined,
      orderBy: { createdAt: 'desc' },
      take: query.limit,
      select: {
        id: true,
        email: true,
        username: true,
        xp: true,
        trustLevel: true,
        createdAt: true,
        _count: {
          select: {
            spots: true,
            catches: true,
            posts: true,
          },
        },
      },
    });

    res.json({ items: users });
  }),
);

adminRouter.get(
  '/spots',
  asyncHandler(async (req, res) => {
    const query = z
      .object({
        q: z.string().max(120).optional(),
        limit: z.coerce.number().min(1).max(200).default(100),
      })
      .parse(req.query);

    const q = query.q?.trim() ?? '';
    const spots = await prisma.fishingSpot.findMany({
      where: q
        ? {
            OR: [
              { name: { contains: q, mode: 'insensitive' } },
              { region: { contains: q, mode: 'insensitive' } },
            ],
          }
        : undefined,
      orderBy: { createdAt: 'desc' },
      take: query.limit,
      select: {
        id: true,
        name: true,
        region: true,
        isPrivate: true,
        createdAt: true,
        owner: { select: { id: true, email: true, username: true } },
        _count: {
          select: {
            catches: true,
            posts: true,
            ratings: true,
            tips: true,
          },
        },
      },
    });

    res.json({ items: spots });
  }),
);

