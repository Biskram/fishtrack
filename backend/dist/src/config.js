import { z } from 'zod';
import 'dotenv/config';
const envSchema = z.object({
    NODE_ENV: z.string().default('development'),
    PORT: z.coerce.number().default(3001),
    HOST: z.string().default('0.0.0.0'),
    DATABASE_URL: z.string().min(1),
    JWT_ACCESS_SECRET: z.string().min(16),
    JWT_REFRESH_SECRET: z.string().min(16),
    JWT_ACCESS_TTL: z.string().default('15m'),
    JWT_REFRESH_TTL: z.string().default('30d'),
    CORS_ORIGIN: z.string().default('*'),
    ADMIN_EMAILS: z.string().default(''),
    PUBLIC_BASE_URL: z.string().url().optional(),
    UPLOAD_DIR: z.string().default('uploads'),
    RATE_LIMIT_WINDOW_MS: z.coerce.number().default(60_000),
    RATE_LIMIT_MAX: z.coerce.number().default(120),
    RUN_STARTUP_BACKFILLS: z
        .string()
        .optional()
        .transform((value) => value === 'true' || value === '1'),
    WEATHERKIT_TEAM_ID: z.string().optional(),
    WEATHERKIT_KEY_ID: z.string().optional(),
    WEATHERKIT_KEY_PATH: z.string().optional(),
    WEATHERKIT_BUNDLE_ID: z.string().optional(),
    WEATHERKIT_HOST: z.string().default('https://weatherkit.apple.com'),
});
export const env = envSchema.parse(process.env);
