-- AlterTable
ALTER TABLE "FishingSpot" ADD COLUMN     "ownerId" TEXT;
ALTER TABLE "FishingSpot" ADD COLUMN     "nameKey" TEXT;

-- Backfill existing rows (dev) to avoid nulls in new constraints later.
UPDATE "FishingSpot" SET "ownerId" = (SELECT "id" FROM "User" ORDER BY "createdAt" ASC LIMIT 1) WHERE "ownerId" IS NULL;
UPDATE "FishingSpot" SET "nameKey" = lower(regexp_replace(trim("name"), '\\s+', ' ', 'g')) WHERE "nameKey" IS NULL;

-- Make required
ALTER TABLE "FishingSpot" ALTER COLUMN "ownerId" SET NOT NULL;
ALTER TABLE "FishingSpot" ALTER COLUMN "nameKey" SET NOT NULL;

-- SavedWater additions
ALTER TABLE "SavedWater" ADD COLUMN     "spotId" TEXT;
ALTER TABLE "SavedWater" ADD COLUMN     "centroidLat" DOUBLE PRECISION;
ALTER TABLE "SavedWater" ADD COLUMN     "centroidLng" DOUBLE PRECISION;

-- Backfill existing SavedWater to point at first spot (dev only)
UPDATE "SavedWater" SET
  "spotId" = (SELECT "id" FROM "FishingSpot" ORDER BY "createdAt" ASC LIMIT 1),
  "centroidLat" = (SELECT "lat" FROM "FishingSpot" ORDER BY "createdAt" ASC LIMIT 1),
  "centroidLng" = (SELECT "lng" FROM "FishingSpot" ORDER BY "createdAt" ASC LIMIT 1)
WHERE "spotId" IS NULL;

ALTER TABLE "SavedWater" ALTER COLUMN "spotId" SET NOT NULL;
ALTER TABLE "SavedWater" ALTER COLUMN "centroidLat" SET NOT NULL;
ALTER TABLE "SavedWater" ALTER COLUMN "centroidLng" SET NOT NULL;

-- Indexes
CREATE INDEX "FishingSpot_ownerId_createdAt_idx" ON "FishingSpot"("ownerId", "createdAt");
CREATE UNIQUE INDEX "FishingSpot_ownerId_nameKey_key" ON "FishingSpot"("ownerId", "nameKey");
CREATE INDEX "SavedWater_spotId_idx" ON "SavedWater"("spotId");

-- Foreign keys
ALTER TABLE "FishingSpot" ADD CONSTRAINT "FishingSpot_ownerId_fkey" FOREIGN KEY ("ownerId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "SavedWater" ADD CONSTRAINT "SavedWater_spotId_fkey" FOREIGN KEY ("spotId") REFERENCES "FishingSpot"("id") ON DELETE CASCADE ON UPDATE CASCADE;

