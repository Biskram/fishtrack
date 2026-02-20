import type { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { env } from '../config.js';
import { HttpError } from '../utils/httpError.js';

export type AuthUser = { userId: string };

declare global {
  // eslint-disable-next-line @typescript-eslint/no-namespace
  namespace Express {
    interface Request {
      auth?: AuthUser;
    }
  }
}

export function requireAuth(req: Request, _res: Response, next: NextFunction) {
  const header = req.header('authorization') ?? '';
  const [type, token] = header.split(' ');
  if (type !== 'Bearer' || !token) throw new HttpError(401, 'Missing bearer token');

  try {
    const payload = jwt.verify(token, env.JWT_ACCESS_SECRET) as { sub: string };
    req.auth = { userId: payload.sub };
    next();
  } catch {
    throw new HttpError(401, 'Invalid token');
  }
}

