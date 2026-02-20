import crypto from 'node:crypto';
import { prisma } from '../prisma.js';
import { appConfig } from '../appConfig.js';

export type TrustLevel = 'NEW' | 'TRUSTED' | 'VERIFIED' | 'LIMITED';
export type PublishDecision =
  | { status: 'PRIVATE'; message: string }
  | { status: 'PENDING'; message: string }
  | { status: 'PUBLISHED'; message: string };

function dayBounds(now: Date) {
  const start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const end = new Date(start.getTime() + 1000 * 60 * 60 * 24);
  return { start, end };
}

export function hashPhotoUrl(photoUrl: string) {
  return crypto.createHash('sha256').update(photoUrl).digest('hex');
}

export async function getPublicQuota(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { trustLevel: true, createdAt: true },
  });
  const trustLevel = (user?.trustLevel ?? 'NEW') as TrustLevel;
  const now = new Date();
  const { start, end } = dayBounds(now);

  const attemptsToday = await prisma.catchEntry.count({
    where: {
      userId,
      publishRequestedAt: { gte: start, lt: end },
      publishStatus: { in: ['PENDING', 'PUBLISHED'] },
    },
  });
  const lastAttempt = await prisma.catchEntry.findFirst({
    where: {
      userId,
      publishRequestedAt: { not: null },
      publishStatus: { in: ['PENDING', 'PUBLISHED'] },
    },
    orderBy: { publishRequestedAt: 'desc' },
    select: { publishRequestedAt: true },
  });

  const cap = appConfig.trust.dailyPublicPostCap[trustLevel] ?? 0;
  const remaining = Math.max(0, cap - attemptsToday);

  const lastAt = lastAttempt?.publishRequestedAt ?? null;
  const cooldownSeconds = appConfig.trust.publicPostCooldownSeconds;
  const cooldownRemainingSeconds =
    lastAt == null
      ? 0
      : Math.max(0, cooldownSeconds - Math.floor((now.getTime() - lastAt.getTime()) / 1000));

  const ageDays = user
    ? Math.floor((now.getTime() - user.createdAt.getTime()) / (1000 * 60 * 60 * 24))
    : 0;

  return {
    trustLevel,
    cap,
    remaining,
    cooldownSeconds,
    cooldownRemainingSeconds,
    ageDays,
  };
}

export async function decidePublish({
  userId,
  trustLevel,
  photoSource,
  capturedAt,
  photoHash,
  shareRequested,
}: {
  userId: string;
  trustLevel: TrustLevel;
  photoSource: 'CAMERA' | 'GALLERY';
  capturedAt: Date | null;
  photoHash: string | null;
  shareRequested: boolean;
}): Promise<PublishDecision> {
  if (!shareRequested) return { status: 'PRIVATE', message: 'Dodano do historii.' };
  if (trustLevel === 'LIMITED') {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie (konto ograniczone).' };
  }

  if (photoSource !== 'CAMERA') {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie. Do feedu trafiają tylko zdjęcia zrobione w aplikacji.' };
  }

  if (!capturedAt) {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie. Aby dodać do feedu, zrób zdjęcie teraz w aplikacji.' };
  }

  const quota = await getPublicQuota(userId);
  if (quota.remaining <= 0) {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie (limit publikacji na dziś).' };
  }
  if (quota.cooldownRemainingSeconds > 0) {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie (chwilę odczekaj i spróbuj ponownie).' };
  }

  const ageSec = Math.floor((Date.now() - capturedAt.getTime()) / 1000);
  if (ageSec < -appConfig.trust.maxCaptureFutureSkewSeconds) {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie (nieprawidłowy czas zdjęcia).' };
  }
  if (ageSec > appConfig.trust.maxCaptureAgeSeconds) {
    return { status: 'PRIVATE', message: 'Zapisano prywatnie. Aby dodać do feedu, zrób zdjęcie teraz w aplikacji.' };
  }

  if (photoHash) {
    const dup = await prisma.catchEntry.findFirst({
      where: {
        userId,
        photoHash,
        publishStatus: { in: ['PENDING', 'PUBLISHED'] },
      },
      select: { id: true },
    });
    if (dup) {
      return { status: 'PRIVATE', message: 'Zapisano prywatnie (wykryto duplikat).' };
    }
  }

  if (trustLevel === 'NEW') {
    const totalPublicAttempts = await prisma.catchEntry.count({
      where: { userId, publishStatus: { in: ['PENDING', 'PUBLISHED'] } },
    });
    if (totalPublicAttempts < appConfig.trust.firstPublicPostsPendingCount) {
      return { status: 'PENDING', message: 'W trakcie sprawdzania (dbamy o jakość feedu).' };
    }
  }

  return { status: 'PUBLISHED', message: 'Opublikowano.' };
}

export async function tryAutoPromote(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { trustLevel: true, createdAt: true },
  });
  if (!user) return;
  if (user.trustLevel !== 'NEW') return;

  const ageDays = Math.floor((Date.now() - user.createdAt.getTime()) / (1000 * 60 * 60 * 24));
  if (ageDays < appConfig.trust.minAccountAgeDaysForTrusted) return;

  const published = await prisma.catchEntry.count({
    where: { userId, publishStatus: 'PUBLISHED' },
  });
  if (published < appConfig.trust.requiredCleanPublicPostsForTrusted) return;

  await prisma.user.update({
    where: { id: userId },
    data: { trustLevel: 'TRUSTED' },
  });
}
