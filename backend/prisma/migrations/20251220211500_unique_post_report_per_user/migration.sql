-- Anti-spam: one report per (user, post).
-- Deduplicate existing rows (keep one arbitrary row per pair).
DELETE FROM "FeedPostReport"
WHERE ctid NOT IN (
  SELECT MIN(ctid)
  FROM "FeedPostReport"
  GROUP BY "userId", "postId"
);

CREATE UNIQUE INDEX IF NOT EXISTS "FeedPostReport_userId_postId_key"
ON "FeedPostReport"("userId", "postId");

