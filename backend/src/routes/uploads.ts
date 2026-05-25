import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
import express, { Router } from 'express';

import { env } from '../config.js';
import { requireAuth } from '../middleware/requireAuth.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { HttpError } from '../utils/httpError.js';

export const uploadsRouter = Router();

const photoTypes = new Map<string, string>([
  ['image/jpeg', '.jpg'],
  ['image/jpg', '.jpg'],
  ['image/png', '.png'],
  ['image/heic', '.heic'],
  ['image/heif', '.heif'],
]);

function publicOrigin(req: express.Request) {
  const configured = env.PUBLIC_BASE_URL?.replace(/\/+$/, '');
  if (configured) return configured;
  return `${req.protocol}://${req.get('host')}`;
}

uploadsRouter.post(
  '/catch-photo',
  requireAuth,
  express.raw({ type: [...photoTypes.keys()], limit: '8mb' }),
  asyncHandler(async (req, res) => {
    const contentType = req.header('content-type')?.split(';')[0]?.trim().toLowerCase();
    const extension = contentType == null ? null : photoTypes.get(contentType);
    if (!extension) throw new HttpError(415, 'Unsupported image type');

    const body = req.body;
    if (!Buffer.isBuffer(body) || body.length === 0) {
      throw new HttpError(400, 'Empty image upload');
    }

    const dir = path.resolve(env.UPLOAD_DIR, 'catches');
    await fs.mkdir(dir, { recursive: true });

    const fileName = `${Date.now()}_${req.auth!.userId}_${crypto.randomUUID()}${extension}`;
    await fs.writeFile(path.join(dir, fileName), body, { flag: 'wx' });

    res.status(201).json({
      url: `${publicOrigin(req)}/uploads/catches/${encodeURIComponent(fileName)}`,
    });
  }),
);
