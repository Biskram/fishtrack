import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { getWeatherKitForecast, weatherKitReady } from '../services/weatherkit.js';
export const forecastRouter = Router();
forecastRouter.get('/', asyncHandler(async (req, res) => {
    const query = z
        .object({
        spotId: z.string().min(1),
        day: z
            .string()
            .optional()
            .transform((v) => (v ? new Date(v) : new Date())),
    })
        .parse(req.query);
    const spot = await prisma.fishingSpot.findUnique({
        where: { id: query.spotId },
        select: { id: true, name: true, lat: true, lng: true, region: true },
    });
    if (!spot)
        return res.status(404).json({ error: 'Spot not found' });
    const day = query.day ?? new Date();
    if (!weatherKitReady()) {
        return res.status(503).json({ error: 'WeatherKit not configured' });
    }
    try {
        const wk = await getWeatherKitForecast({
            lat: spot.lat,
            lng: spot.lng,
            day,
        });
        return res.json({
            spot: {
                id: spot.id,
                name: spot.name,
                region: spot.region ?? 'Polska',
            },
            ...wk,
        });
    }
    catch (error) {
        console.warn('WeatherKit failed.', error);
        return res.status(502).json({ error: 'WeatherKit failed' });
    }
}));
