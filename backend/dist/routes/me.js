import { Router } from 'express';
import { prisma } from '../prisma.js';
import { requireAuth } from '../middleware/requireAuth.js';
export const meRouter = Router();
meRouter.get('/', requireAuth, async (req, res) => {
    const userId = req.auth.userId;
    const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { id: true, email: true, username: true, xp: true, createdAt: true },
    });
    res.json(user);
});
