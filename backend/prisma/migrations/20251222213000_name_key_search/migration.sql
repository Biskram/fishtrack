-- Add diacritics-insensitive key used for matching across users.
ALTER TABLE "FishingSpot" ADD COLUMN IF NOT EXISTS "nameKeySearch" TEXT;
ALTER TABLE "SavedWater" ADD COLUMN IF NOT EXISTS "nameKeySearch" TEXT;

CREATE INDEX IF NOT EXISTS "FishingSpot_nameKeySearch_idx" ON "FishingSpot"("nameKeySearch");
CREATE INDEX IF NOT EXISTS "SavedWater_nameKeySearch_idx" ON "SavedWater"("nameKeySearch");

