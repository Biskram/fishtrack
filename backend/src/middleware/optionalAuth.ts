import type { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { env } from '../config.js';

export function optionalAuth(req: Request, _res: Response, next: NextFunction) {
  const header = req.header('authorization') ?? '';
  const [type, token] = header.split(' ');
  if (type !== 'Bearer' || !token) return next();

  try {
    const payload = jwt.verify(token, env.JWT_ACCESS_SECRET) as { sub: string };
    req.auth = { userId: payload.sub };
  } catch {
    // Ignore invalid tokens for optional auth.
  }
  return next();
}

