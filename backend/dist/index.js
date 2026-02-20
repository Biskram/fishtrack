import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import rateLimit from 'express-rate-limit';
import { env } from './config.js';
import { errorHandler } from './middleware/errorHandler.js';
import { router as apiRouter } from './routes/index.js';
const app = express();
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
app.use(errorHandler);
app.listen(env.PORT, () => {
    // eslint-disable-next-line no-console
    console.log(`FishTrack API listening on :${env.PORT}`);
});
