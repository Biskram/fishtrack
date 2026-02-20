/*
  Warnings:

  - A unique constraint covering the columns `[ownerId,hydroFeatureId]` on the table `FishingSpot` will be added. If there are existing duplicate values, this will fail.

*/
-- AlterTable
ALTER TABLE "FishingSpot" ADD COLUMN     "hydroFeatureId" TEXT;

-- CreateTable
CREATE TABLE "Follow" (
    "id" TEXT NOT NULL,
    "followerId" TEXT NOT NULL,
    "followingId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Follow_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Follow_followerId_createdAt_idx" ON "Follow"("followerId", "createdAt");

-- CreateIndex
CREATE INDEX "Follow_followingId_createdAt_idx" ON "Follow"("followingId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "Follow_followerId_followingId_key" ON "Follow"("followerId", "followingId");

-- CreateIndex
CREATE INDEX "FishingSpot_hydroFeatureId_idx" ON "FishingSpot"("hydroFeatureId");

-- CreateIndex
CREATE UNIQUE INDEX "FishingSpot_ownerId_hydroFeatureId_key" ON "FishingSpot"("ownerId", "hydroFeatureId");

-- AddForeignKey
ALTER TABLE "Follow" ADD CONSTRAINT "Follow_followerId_fkey" FOREIGN KEY ("followerId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Follow" ADD CONSTRAINT "Follow_followingId_fkey" FOREIGN KEY ("followingId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "FishingSpot" ADD CONSTRAINT "FishingSpot_hydroFeatureId_fkey" FOREIGN KEY ("hydroFeatureId") REFERENCES "HydroFeature"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
