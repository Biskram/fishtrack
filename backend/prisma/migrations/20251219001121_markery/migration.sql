-- CreateEnum
CREATE TYPE "OsmElementType" AS ENUM ('NODE', 'WAY', 'RELATION');

-- CreateTable
CREATE TABLE "WaterBody" (
    "id" TEXT NOT NULL,
    "osmType" "OsmElementType" NOT NULL,
    "osmId" TEXT NOT NULL,
    "name" TEXT,
    "waterType" TEXT,
    "lat" DOUBLE PRECISION NOT NULL,
    "lng" DOUBLE PRECISION NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "WaterBody_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "WaterBody_lat_lng_idx" ON "WaterBody"("lat", "lng");

-- CreateIndex
CREATE INDEX "WaterBody_name_idx" ON "WaterBody"("name");

-- CreateIndex
CREATE UNIQUE INDEX "WaterBody_osmType_osmId_key" ON "WaterBody"("osmType", "osmId");
