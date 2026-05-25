import { Router } from 'express';
import { authRouter } from './auth.js';
import { spotsRouter } from './spots.js';
import { meRouter } from './me.js';
import { watersRouter } from './waters.js';
import { sessionsRouter } from './sessions.js';
import { feedRouter } from './feed.js';
import { homeRouter } from './home.js';
import { forecastRouter } from './forecast.js';
import { usersRouter } from './users.js';
import { adminRouter } from './admin.js';
import { uploadsRouter } from './uploads.js';

export const router = Router();

router.use('/auth', authRouter);
router.use('/spots', spotsRouter);
router.use('/me', meRouter);
router.use('/waters', watersRouter);
router.use('/sessions', sessionsRouter);
router.use('/feed', feedRouter);
router.use('/home', homeRouter);
router.use('/forecast', forecastRouter);
router.use('/users', usersRouter);
router.use('/admin', adminRouter);
router.use('/uploads', uploadsRouter);
