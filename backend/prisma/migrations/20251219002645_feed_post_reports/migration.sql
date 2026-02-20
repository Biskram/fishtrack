-- CreateTable
CREATE TABLE "FeedPostReport" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "postId" TEXT NOT NULL,
    "reason" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "FeedPostReport_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "FeedPostReport_postId_createdAt_idx" ON "FeedPostReport"("postId", "createdAt");

-- CreateIndex
CREATE INDEX "FeedPostReport_userId_createdAt_idx" ON "FeedPostReport"("userId", "createdAt");

-- AddForeignKey
ALTER TABLE "FeedPostReport" ADD CONSTRAINT "FeedPostReport_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "FeedPostReport" ADD CONSTRAINT "FeedPostReport_postId_fkey" FOREIGN KEY ("postId") REFERENCES "FeedPost"("id") ON DELETE CASCADE ON UPDATE CASCADE;
