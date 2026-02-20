-- Spot reviews with categories + helpful votes.

ALTER TABLE "SpotRating" ADD COLUMN "cleanliness" INTEGER;
ALTER TABLE "SpotRating" ADD COLUMN "bites" INTEGER;
ALTER TABLE "SpotRating" ADD COLUMN "fishCondition" INTEGER;
ALTER TABLE "SpotRating" ADD COLUMN "access" INTEGER;
ALTER TABLE "SpotRating" ADD COLUMN "quiet" INTEGER;
ALTER TABLE "SpotRating" ADD COLUMN "fishingSpots" INTEGER;

UPDATE "SpotRating"
SET "cleanliness" = COALESCE("rating", 3),
    "bites" = COALESCE("rating", 3),
    "fishCondition" = COALESCE("rating", 3),
    "access" = COALESCE("rating", 3),
    "quiet" = COALESCE("rating", 3),
    "fishingSpots" = COALESCE("rating", 3)
WHERE "cleanliness" IS NULL
   OR "bites" IS NULL
   OR "fishCondition" IS NULL
   OR "access" IS NULL
   OR "quiet" IS NULL
   OR "fishingSpots" IS NULL;

ALTER TABLE "SpotRating" ALTER COLUMN "cleanliness" SET NOT NULL;
ALTER TABLE "SpotRating" ALTER COLUMN "bites" SET NOT NULL;
ALTER TABLE "SpotRating" ALTER COLUMN "fishCondition" SET NOT NULL;
ALTER TABLE "SpotRating" ALTER COLUMN "access" SET NOT NULL;
ALTER TABLE "SpotRating" ALTER COLUMN "quiet" SET NOT NULL;
ALTER TABLE "SpotRating" ALTER COLUMN "fishingSpots" SET NOT NULL;

ALTER TABLE "SpotRating" ALTER COLUMN "cleanliness" SET DEFAULT 3;
ALTER TABLE "SpotRating" ALTER COLUMN "bites" SET DEFAULT 3;
ALTER TABLE "SpotRating" ALTER COLUMN "fishCondition" SET DEFAULT 3;
ALTER TABLE "SpotRating" ALTER COLUMN "access" SET DEFAULT 3;
ALTER TABLE "SpotRating" ALTER COLUMN "quiet" SET DEFAULT 3;
ALTER TABLE "SpotRating" ALTER COLUMN "fishingSpots" SET DEFAULT 3;

ALTER TABLE "SpotRating" DROP COLUMN "rating";

CREATE TABLE "SpotRatingVote" (
  "id" TEXT NOT NULL,
  "ratingId" TEXT NOT NULL,
  "userId" TEXT NOT NULL,
  "helpful" BOOLEAN NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "SpotRatingVote_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "SpotRatingVote_ratingId_userId_key"
ON "SpotRatingVote"("ratingId", "userId");

CREATE INDEX "SpotRatingVote_ratingId_idx" ON "SpotRatingVote"("ratingId");
CREATE INDEX "SpotRatingVote_userId_idx" ON "SpotRatingVote"("userId");

ALTER TABLE "SpotRatingVote"
ADD CONSTRAINT "SpotRatingVote_ratingId_fkey"
FOREIGN KEY ("ratingId") REFERENCES "SpotRating"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SpotRatingVote"
ADD CONSTRAINT "SpotRatingVote_userId_fkey"
FOREIGN KEY ("userId") REFERENCES "User"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
