import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../prisma.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { getWeatherKitForecast, weatherKitReady } from '../services/weatherkit.js';
export const homeRouter = Router();
function dayKey(dt) {
    const d = new Date(dt.getFullYear(), dt.getMonth(), dt.getDate());
    const y = String(d.getFullYear()).padStart(4, '0');
    const m = String(d.getMonth() + 1).padStart(2, '0');
    const dd = String(d.getDate()).padStart(2, '0');
    return `${y}-${m}-${dd}`;
}
homeRouter.get('/', asyncHandler(async (req, res) => {
    const query = z
        .object({
        lat: z.coerce.number().optional(),
        lng: z.coerce.number().optional(),
    })
        .parse(req.query);
    const now = new Date();
    const startOfDay = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const endOfDay = new Date(startOfDay.getTime() + 1000 * 60 * 60 * 24);
    const activeAnglers = await prisma.fishingSession.count({
        where: { endedAt: null, startedAt: { gte: new Date(Date.now() - 1000 * 60 * 60 * 8) } },
    });
    const breakdown = await prisma.catchEntry.groupBy({
        by: ['fish'],
        where: { createdAt: { gte: startOfDay, lt: endOfDay } },
        _count: { fish: true },
        orderBy: { _count: { fish: 'desc' } },
        take: 8,
    });
    const breakdownByFish = breakdown.map((b) => ({ fish: b.fish, count: b._count.fish }));
    const fishCaughtTotal = breakdownByFish.reduce((sum, it) => sum + it.count, 0);
    const bestFishToday = breakdownByFish.length > 0 ? breakdownByFish[0].fish : 'Okoń';
    const bestWhyToday = breakdownByFish.length === 0
        ? 'Brak danych z dzisiaj — dodaj pierwszy połów i odpalimy statystyki.'
        : 'Najwięcej zgłoszeń z dzisiaj (liczymy tylko pierwsze 3 gatunki/dzień na osobę).';
    const topPosts = await prisma.feedPost.findMany({
        where: { createdAt: { gte: new Date(Date.now() - 1000 * 60 * 60 * 24 * 3) } },
        orderBy: [{ likes: { _count: 'desc' } }, { createdAt: 'desc' }],
        take: 18,
        select: {
            id: true,
            fish: true,
            photoUrl: true,
            createdAt: true,
            lengthCm: true,
            weightKg: true,
            user: { select: { username: true } },
            spot: { select: { id: true, name: true, region: true, lat: true, lng: true, hydroFeatureId: true } },
            _count: { select: { likes: true } },
        },
    });
    if (!weatherKitReady()) {
        return res.status(503).json({ error: 'WeatherKit not configured' });
    }
    let lat = query.lat;
    let lng = query.lng;
    if (lat === undefined || lng === undefined) {
        const fallbackSpot = await prisma.fishingSpot.findFirst({
            orderBy: { createdAt: 'desc' },
            select: { lat: true, lng: true },
        });
        if (!fallbackSpot) {
            return res.status(400).json({ error: 'lat/lng required' });
        }
        lat = fallbackSpot.lat;
        lng = fallbackSpot.lng;
    }
    const ratingForScore = (score) => {
        if (score >= 75)
            return 'Bardzo dobre warunki 🎣';
        if (score >= 55)
            return 'Dobre warunki 🎣';
        if (score >= 35)
            return 'Średnie warunki';
        return 'Słabe warunki';
    };
    const dayLabel = (date, isToday) => {
        if (isToday)
            return 'Dziś';
        const fmt = new Intl.DateTimeFormat('pl-PL', { weekday: 'short' });
        const label = fmt.format(date);
        return label.replace('.', '');
    };
    const recommendationsFor = (score) => {
        const base = [
            {
                fish: 'Okoń',
                weight: 1.05,
                why: 'Stabilne ciśnienie + lekki wiatr = aktywny żer przy spadach.',
            },
            {
                fish: 'Szczupak',
                weight: 0.92,
                why: 'Zachmurzenie i umiarkowany wiatr sprzyjają atakom na płyciznach.',
            },
            {
                fish: 'Sandacz',
                weight: 0.85,
                why: 'Najlepiej o świcie i po zmroku przy spokojnej wodzie.',
            },
        ];
        return base.map((entry) => ({
            fish: entry.fish,
            score0to100: Math.max(0, Math.min(100, Math.round(score * entry.weight))),
            why: entry.why,
        }));
    };
    let todayForecast;
    const weekForecast = [];
    try {
        for (let i = 0; i < 7; i += 1) {
            const date = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i);
            const wk = await getWeatherKitForecast({ lat, lng, day: date });
            if (i === 0)
                todayForecast = wk;
            weekForecast.push({
                id: `day_${i}`,
                label: dayLabel(date, i === 0),
                score0to100: wk.dayScore,
                isToday: i === 0,
                recommendations: recommendationsFor(wk.dayScore),
            });
        }
    }
    catch (error) {
        console.warn('WeatherKit failed.', error);
        return res.status(502).json({ error: 'WeatherKit failed' });
    }
    const weatherNow = todayForecast?.weatherNow;
    if (!weatherNow) {
        return res.status(502).json({ error: 'WeatherKit missing weatherNow' });
    }
    res.json({
        weather: {
            tempC: weatherNow.tempC,
            pressureHpa: weatherNow.pressureHpa,
            windKmh: weatherNow.windKmh,
            description: weatherNow.description,
            rating: ratingForScore(todayForecast?.dayScore ?? 0),
        },
        stats: {
            fishCaught: fishCaughtTotal,
            mostActiveRegion: 'Polska',
            opinion: ratingForScore(todayForecast?.dayScore ?? 0),
            activeAnglers,
            fishCaughtTotal,
            bestFishToday,
            bestWhyToday,
            breakdownByFish,
        },
        weekForecast,
        topPosts: topPosts.map((p) => ({
            id: p.id,
            user: p.user.username,
            fish: p.fish,
            region: p.spot.region ?? 'Polska',
            spotId: p.spot.id,
            spotName: p.spot.name,
            hydroFeatureId: p.spot.hydroFeatureId ?? null,
            likes: p._count.likes,
            imageUrl: p.photoUrl,
            timeLabel: dayKey(p.createdAt) === dayKey(now) ? 'Dziś' : 'Ostatnio',
            lat: p.spot.lat,
            lng: p.spot.lng,
        })),
        recentPhotos: topPosts.slice(0, 6).map((p, i) => ({
            id: `home_photo_${i}`,
            user: p.user.username,
            fish: p.fish,
            likes: p._count.likes,
            imageUrl: p.photoUrl,
        })),
    });
}));
