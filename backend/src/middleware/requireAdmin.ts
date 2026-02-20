import type { NextFunction, Request, Response } from 'express';

import { prisma } from '../prisma.js';
import { env } from '../config.js';
import { HttpError } from '../utils/httpError.js';

const adminEmailSet = new Set(
  env.ADMIN_EMAILS.split(',')
    .map((value) => value.trim().toLowerCase())
    .filter(Boolean),
);

export async function requireAdmin(
  req: Request,
  _res: Response,
  next: NextFunction,
) {
  const userId = req.auth?.userId;
  if (!userId) {
    throw new HttpError(401, 'Missing auth');
  }

  if (adminEmailSet.size === 0) {
    throw new HttpError(
      403,
      'Admin panel disabled: configure ADMIN_EMAILS environment variable',
    );
  }

  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { email: true },
  });
  const email = user?.email?.trim().toLowerCase() ?? '';
  if (!adminEmailSet.has(email)) {
    throw new HttpError(403, 'Forbidden');
  }

  next();
}

