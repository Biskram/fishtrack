-- AlterTable
ALTER TABLE "FishingSpot" ADD COLUMN     "isPrivate" BOOLEAN NOT NULL DEFAULT false;

-- CreateIndex
CREATE INDEX "FishingSpot_ownerId_isPrivate_idx" ON "FishingSpot"("ownerId", "isPrivate");
