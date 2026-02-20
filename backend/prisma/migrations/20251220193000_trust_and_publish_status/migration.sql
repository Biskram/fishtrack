-- Add trust levels and catch publish statuses.

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'AccountTrustLevel') THEN
    CREATE TYPE "AccountTrustLevel" AS ENUM ('NEW', 'TRUSTED', 'VERIFIED', 'LIMITED');
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'CatchPublishStatus') THEN
    CREATE TYPE "CatchPublishStatus" AS ENUM ('PRIVATE', 'PENDING', 'PUBLISHED');
  END IF;
END $$;

ALTER TABLE "User"
  ADD COLUMN IF NOT EXISTS "trustLevel" "AccountTrustLevel" NOT NULL DEFAULT 'NEW';

ALTER TABLE "CatchEntry"
  ADD COLUMN IF NOT EXISTS "publishStatus" "CatchPublishStatus" NOT NULL DEFAULT 'PRIVATE',
  ADD COLUMN IF NOT EXISTS "publishRequestedAt" TIMESTAMP(3),
  ADD COLUMN IF NOT EXISTS "publishMessage" TEXT,
  ADD COLUMN IF NOT EXISTS "photoHash" TEXT,
  ADD COLUMN IF NOT EXISTS "shareXpGranted" BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS "CatchEntry_userId_publishRequestedAt_idx"
  ON "CatchEntry" ("userId", "publishRequestedAt");

