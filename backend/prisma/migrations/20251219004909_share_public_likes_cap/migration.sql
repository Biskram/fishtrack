-- AlterTable
ALTER TABLE "CatchEntry" ADD COLUMN     "sharedPublic" BOOLEAN NOT NULL DEFAULT false;

-- AlterTable
ALTER TABLE "Like" ADD COLUMN     "xpGranted" BOOLEAN NOT NULL DEFAULT false;
