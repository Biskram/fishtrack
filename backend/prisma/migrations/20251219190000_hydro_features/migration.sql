-- CreateEnum
CREATE TYPE "HydroSource" AS ENUM ('OSM', 'BDOT10K');

-- CreateEnum
CREATE TYPE "HydroGeometryKind" AS ENUM ('POLYGON', 'POLYLINE');

-- CreateEnum
CREATE TYPE "HydroFeatureType" AS ENUM ('LAKE', 'POND', 'RESERVOIR', 'RIVER', 'STREAM', 'CANAL', 'OTHER');

-- CreateTable
CREATE TABLE "HydroFeature" (
    "id" TEXT NOT NULL,
    "source" "HydroSource" NOT NULL,
    "externalId" TEXT NOT NULL,
    "name" TEXT,
    "featureType" "HydroFeatureType" NOT NULL,
    "geometryKind" "HydroGeometryKind" NOT NULL,
    "bboxMinLat" DOUBLE PRECISION NOT NULL,
    "bboxMinLng" DOUBLE PRECISION NOT NULL,
    "bboxMaxLat" DOUBLE PRECISION NOT NULL,
    "bboxMaxLng" DOUBLE PRECISION NOT NULL,
    "centroidLat" DOUBLE PRECISION NOT NULL,
    "centroidLng" DOUBLE PRECISION NOT NULL,
    "geom" JSONB NOT NULL,
    "geomLow" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "HydroFeature_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "HydroFeature_source_externalId_key" ON "HydroFeature"("source", "externalId");

-- CreateIndex
CREATE INDEX "HydroFeature_bboxMinLat_bboxMaxLat_idx" ON "HydroFeature"("bboxMinLat", "bboxMaxLat");

-- CreateIndex
CREATE INDEX "HydroFeature_bboxMinLng_bboxMaxLng_idx" ON "HydroFeature"("bboxMinLng", "bboxMaxLng");

-- CreateIndex
CREATE INDEX "HydroFeature_centroidLat_centroidLng_idx" ON "HydroFeature"("centroidLat", "centroidLng");

-- CreateIndex
CREATE INDEX "HydroFeature_name_idx" ON "HydroFeature"("name");

