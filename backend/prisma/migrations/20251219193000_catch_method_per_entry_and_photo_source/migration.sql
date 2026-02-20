-- AlterTable
ALTER TABLE "FishingSession" ALTER COLUMN "method" DROP NOT NULL;

-- CreateEnum
CREATE TYPE "PhotoSource" AS ENUM ('CAMERA', 'GALLERY');

-- AlterTable
ALTER TABLE "CatchEntry" ADD COLUMN     "photoSource" "PhotoSource" NOT NULL DEFAULT 'CAMERA';

