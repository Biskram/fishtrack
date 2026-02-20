-- CreateTable
CREATE TABLE "SavedWater" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "nameKey" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "SavedWater_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "SavedWater_userId_createdAt_idx" ON "SavedWater"("userId", "createdAt");

-- CreateIndex
CREATE INDEX "SavedWater_nameKey_idx" ON "SavedWater"("nameKey");

-- CreateIndex
CREATE UNIQUE INDEX "SavedWater_userId_nameKey_key" ON "SavedWater"("userId", "nameKey");

-- AddForeignKey
ALTER TABLE "SavedWater" ADD CONSTRAINT "SavedWater_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

