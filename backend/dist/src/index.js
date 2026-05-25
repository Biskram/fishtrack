import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import rateLimit from 'express-rate-limit';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { env } from './config.js';
import { errorHandler } from './middleware/errorHandler.js';
import { router as apiRouter } from './routes/index.js';
import { ensureDevSeed } from './services/devSeed.js';
import { ensureNameKeySearchBackfill } from './services/nameKeySearch.js';
import { ensureHydroLinkBackfill } from './services/hydroLinkBackfill.js';
const app = express();
app.set('trust proxy', true);
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const uploadsDir = path.resolve(env.UPLOAD_DIR);
const adminStaticDirCandidates = [
    path.resolve(__dirname, '../public/admin'),
    path.resolve(__dirname, '../../public/admin'),
];
const adminStaticDir = adminStaticDirCandidates.find((p) => fs.existsSync(p)) ??
    adminStaticDirCandidates[0];
fs.mkdirSync(path.join(uploadsDir, 'catches'), { recursive: true });
app.use(helmet());
app.use(cors({
    origin: env.CORS_ORIGIN === '*' ? true : env.CORS_ORIGIN.split(','),
    credentials: true,
}));
app.use(express.json({ limit: '1mb' }));
app.use(morgan('dev'));
app.use(rateLimit({
    windowMs: env.RATE_LIMIT_WINDOW_MS,
    limit: env.RATE_LIMIT_MAX,
    standardHeaders: true,
    legacyHeaders: false,
}));
app.get('/api/health', (_req, res) => res.json({ ok: true }));
app.use('/api', apiRouter);
app.use('/uploads', express.static(uploadsDir));
app.use('/admin', express.static(adminStaticDir));
app.use(errorHandler);
app.listen(env.PORT, env.HOST, () => {
    // eslint-disable-next-line no-console
    console.log(`FishTrack API listening on ${env.HOST}:${env.PORT}`);
});
ensureDevSeed().catch((e) => {
    // eslint-disable-next-line no-console
    console.warn('Dev seed failed:', e);
});
if (env.NODE_ENV === 'development' || env.RUN_STARTUP_BACKFILLS) {
    ensureNameKeySearchBackfill().catch((e) => {
        // eslint-disable-next-line no-console
        console.warn('nameKeySearch backfill failed:', e);
    });
    ensureHydroLinkBackfill().catch((e) => {
        // eslint-disable-next-line no-console
        console.warn('hydro link backfill failed:', e);
    });
}
