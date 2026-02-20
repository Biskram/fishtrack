-- Community extensions: comments for reviews and user tips with helpful votes.

CREATE TABLE "SpotRatingComment" (
  "id" TEXT NOT NULL,
  "ratingId" TEXT NOT NULL,
  "userId" TEXT NOT NULL,
  "text" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "SpotRatingComment_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "SpotRatingComment_ratingId_createdAt_idx"
ON "SpotRatingComment"("ratingId", "createdAt");

CREATE INDEX "SpotRatingComment_userId_createdAt_idx"
ON "SpotRatingComment"("userId", "createdAt");

ALTER TABLE "SpotRatingComment"
ADD CONSTRAINT "SpotRatingComment_ratingId_fkey"
FOREIGN KEY ("ratingId") REFERENCES "SpotRating"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SpotRatingComment"
ADD CONSTRAINT "SpotRatingComment_userId_fkey"
FOREIGN KEY ("userId") REFERENCES "User"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

CREATE TABLE "SpotTip" (
  "id" TEXT NOT NULL,
  "spotId" TEXT NOT NULL,
  "userId" TEXT NOT NULL,
  "text" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "SpotTip_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "SpotTip_spotId_createdAt_idx" ON "SpotTip"("spotId", "createdAt");
CREATE INDEX "SpotTip_userId_createdAt_idx" ON "SpotTip"("userId", "createdAt");

ALTER TABLE "SpotTip"
ADD CONSTRAINT "SpotTip_spotId_fkey"
FOREIGN KEY ("spotId") REFERENCES "FishingSpot"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SpotTip"
ADD CONSTRAINT "SpotTip_userId_fkey"
FOREIGN KEY ("userId") REFERENCES "User"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

CREATE TABLE "SpotTipVote" (
  "id" TEXT NOT NULL,
  "tipId" TEXT NOT NULL,
  "userId" TEXT NOT NULL,
  "helpful" BOOLEAN NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "SpotTipVote_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "SpotTipVote_tipId_userId_key" ON "SpotTipVote"("tipId", "userId");
CREATE INDEX "SpotTipVote_tipId_idx" ON "SpotTipVote"("tipId");
CREATE INDEX "SpotTipVote_userId_idx" ON "SpotTipVote"("userId");

ALTER TABLE "SpotTipVote"
ADD CONSTRAINT "SpotTipVote_tipId_fkey"
FOREIGN KEY ("tipId") REFERENCES "SpotTip"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SpotTipVote"
ADD CONSTRAINT "SpotTipVote_userId_fkey"
FOREIGN KEY ("userId") REFERENCES "User"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
