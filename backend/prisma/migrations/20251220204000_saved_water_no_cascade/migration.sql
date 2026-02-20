-- Prevent data loss: deleting a SavedWater must not delete FishingSpot (and its sessions/catches).
ALTER TABLE "SavedWater" DROP CONSTRAINT IF EXISTS "SavedWater_spotId_fkey";

ALTER TABLE "SavedWater"
ADD CONSTRAINT "SavedWater_spotId_fkey"
FOREIGN KEY ("spotId") REFERENCES "FishingSpot"("id")
ON DELETE RESTRICT
ON UPDATE CASCADE;

