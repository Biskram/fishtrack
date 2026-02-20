import jwt from 'jsonwebtoken';
import { env } from '../config.js';
import { HttpError } from '../utils/httpError.js';
export function requireAuth(req, _res, next) {
    const header = req.header('authorization') ?? '';
    const [type, token] = header.split(' ');
    if (type !== 'Bearer' || !token)
        throw new HttpError(401, 'Missing bearer token');
    try {
        const payload = jwt.verify(token, env.JWT_ACCESS_SECRET);
        req.auth = { userId: payload.sub };
        next();
    }
    catch {
        throw new HttpError(401, 'Invalid token');
    }
}
