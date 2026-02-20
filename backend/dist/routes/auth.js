import { Router } from 'express';
import { z } from 'zod';
import bcrypt from 'bcryptjs';
import { prisma } from '../prisma.js';
import { HttpError } from '../utils/httpError.js';
import { issueTokens, rotateRefreshToken, revokeRefreshToken } from '../services/authService.js';
export const authRouter = Router();
authRouter.post('/register', async (req, res) => {
    const body = z
        .object({
        email: z.string().email(),
        username: z.string().min(3).max(32),
        password: z.string().min(8).max(128),
    })
        .parse(req.body);
    const existing = await prisma.user.findFirst({
        where: { OR: [{ email: body.email }, { username: body.username }] },
        select: { id: true },
    });
    if (existing)
        throw new HttpError(409, 'Email or username already used');
    const passwordHash = await bcrypt.hash(body.password, 10);
    const user = await prisma.user.create({
        data: { email: body.email, username: body.username, passwordHash },
        select: { id: true },
    });
    const tokens = await issueTokens(user.id);
    res.json(tokens);
});
authRouter.post('/login', async (req, res) => {
    const body = z
        .object({
        email: z.string().email(),
        password: z.string().min(1),
    })
        .parse(req.body);
    const user = await prisma.user.findUnique({
        where: { email: body.email },
        select: { id: true, passwordHash: true },
    });
    if (!user)
        throw new HttpError(401, 'Invalid credentials');
    const ok = await bcrypt.compare(body.password, user.passwordHash);
    if (!ok)
        throw new HttpError(401, 'Invalid credentials');
    const tokens = await issueTokens(user.id);
    res.json(tokens);
});
authRouter.post('/refresh', async (req, res) => {
    const body = z.object({ refreshToken: z.string().min(1) }).parse(req.body);
    const tokens = await rotateRefreshToken(body.refreshToken);
    res.json(tokens);
});
authRouter.post('/logout', async (req, res) => {
    const body = z.object({ refreshToken: z.string().min(1) }).parse(req.body);
    await revokeRefreshToken(body.refreshToken);
    res.json({ ok: true });
});
