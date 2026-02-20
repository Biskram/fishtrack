import { Router } from 'express';
import { authRouter } from './auth.js';
import { spotsRouter } from './spots.js';
import { meRouter } from './me.js';
export const router = Router();
router.use('/auth', authRouter);
router.use('/spots', spotsRouter);
router.use('/me', meRouter);
