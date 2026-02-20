import jwt from 'jsonwebtoken';
import bcrypt from 'bcryptjs';
import { env } from '../config.js';
import { prisma } from '../prisma.js';
import { HttpError } from '../utils/httpError.js';

function signAccessToken(userId: string) {
  return jwt.sign({}, env.JWT_ACCESS_SECRET, {
    subject: userId,
    expiresIn: env.JWT_ACCESS_TTL as unknown as jwt.SignOptions['expiresIn'],
  });
}

function signRefreshToken(userId: string) {
  return jwt.sign({}, env.JWT_REFRESH_SECRET, {
    subject: userId,
    expiresIn: env.JWT_REFRESH_TTL as unknown as jwt.SignOptions['expiresIn'],
  });
}

export async function issueTokens(userId: string) {
  const accessToken = signAccessToken(userId);
  const refreshToken = signRefreshToken(userId);

  const decoded = jwt.decode(refreshToken) as { exp?: number } | null;
  const expiresAt = new Date(((decoded?.exp ?? 0) * 1000) || Date.now());
  const tokenHash = await bcrypt.hash(refreshToken, 10);

  await prisma.refreshToken.create({
    data: { userId, tokenHash, expiresAt },
  });

  return { accessToken, refreshToken };
}

export async function rotateRefreshToken(refreshToken: string) {
  let userId: string;
  try {
    const payload = jwt.verify(refreshToken, env.JWT_REFRESH_SECRET) as { sub: string };
    userId = payload.sub;
  } catch {
    throw new HttpError(401, 'Invalid refresh token');
  }

  const tokens = await prisma.refreshToken.findMany({
    where: { userId, revokedAt: null, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
    take: 20,
  });

  const match = await findMatchingToken(tokens, refreshToken);
  if (!match) throw new HttpError(401, 'Refresh token not recognized');

  await prisma.refreshToken.update({
    where: { id: match.id },
    data: { revokedAt: new Date() },
  });

  return issueTokens(userId);
}

export async function revokeRefreshToken(refreshToken: string) {
  const decoded = jwt.decode(refreshToken) as { sub?: string } | null;
  const userId = decoded?.sub;
  if (!userId) return;

  const tokens = await prisma.refreshToken.findMany({
    where: { userId, revokedAt: null },
    orderBy: { createdAt: 'desc' },
    take: 50,
  });

  const match = await findMatchingToken(tokens, refreshToken);
  if (!match) return;

  await prisma.refreshToken.update({
    where: { id: match.id },
    data: { revokedAt: new Date() },
  });
}

async function findMatchingToken(
  tokens: Array<{ id: string; tokenHash: string }>,
  refreshToken: string,
) {
  for (const t of tokens) {
    const ok = await bcrypt.compare(refreshToken, t.tokenHash);
    if (ok) return t;
  }
  return null;
}
