import fs from 'node:fs/promises';
import jwt from 'jsonwebtoken';
import { env } from '../config.js';
const DEFAULT_HOST = 'https://weatherkit.apple.com';
const WEATHERKIT_DATASETS = 'currentWeather,forecastHourly,forecastDaily';
let cachedToken = null;
function isConfigured() {
    return Boolean(env.WEATHERKIT_TEAM_ID &&
        env.WEATHERKIT_KEY_ID &&
        env.WEATHERKIT_KEY_PATH &&
        env.WEATHERKIT_BUNDLE_ID);
}
async function getToken() {
    if (!isConfigured()) {
        throw new Error('WeatherKit not configured');
    }
    const now = Math.floor(Date.now() / 1000);
    if (cachedToken && cachedToken.exp - 60 > now) {
        return cachedToken.token;
    }
    const privateKey = await fs.readFile(env.WEATHERKIT_KEY_PATH, 'utf8');
    const exp = now + 60 * 55;
    const token = jwt.sign({
        iss: env.WEATHERKIT_TEAM_ID,
        iat: now,
        exp,
        sub: env.WEATHERKIT_BUNDLE_ID,
    }, privateKey, {
        algorithm: 'ES256',
        header: {
            alg: 'ES256',
            kid: env.WEATHERKIT_KEY_ID,
            id: `${env.WEATHERKIT_TEAM_ID}.${env.WEATHERKIT_BUNDLE_ID}`,
        },
    });
    cachedToken = { token, exp };
    return token;
}
function toPercent(value) {
    if (value === undefined || value === null || Number.isNaN(value))
        return 0;
    if (value <= 1)
        return Math.round(value * 100);
    return Math.round(value);
}
function toHumidityPercent(value) {
    if (value === undefined || value === null || Number.isNaN(value))
        return 0;
    if (value <= 1)
        return Math.round(value * 100);
    return Math.round(value);
}
function toMm(value) {
    if (value === undefined || value === null || Number.isNaN(value))
        return 0;
    return Math.round(value * 10) / 10;
}
function toWindMs(value) {
    if (value === undefined || value === null || Number.isNaN(value))
        return 0;
    // WeatherKit windSpeed is already in m/s.
    return Math.round(value * 10) / 10;
}
function isValidTimeZone(value) {
    if (!value || typeof value !== 'string')
        return false;
    try {
        new Intl.DateTimeFormat('en-US', { timeZone: value });
        return true;
    }
    catch {
        return false;
    }
}
function resolveTimeZone(data) {
    const candidates = [
        data.timezone,
        data.timeZone,
        data.timeZoneName,
        data.currentWeather?.metadata?.timeZone,
        data.currentWeather?.metadata?.timezone,
        data.forecastDaily?.metadata?.timeZone,
        data.forecastDaily?.metadata?.timezone,
        data.forecastHourly?.metadata?.timeZone,
        data.forecastHourly?.metadata?.timezone,
        data.forecastAstronomy?.metadata?.timeZone,
        data.forecastAstronomy?.metadata?.timezone,
    ];
    for (const candidate of candidates) {
        if (isValidTimeZone(candidate))
            return candidate;
    }
    return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
}
function formatHourLabel(date, timeZone) {
    const fmt = new Intl.DateTimeFormat('pl-PL', {
        timeZone,
        hour: '2-digit',
        minute: '2-digit',
        hour12: false,
    });
    const parts = fmt.formatToParts(date);
    const hour = parts.find((p) => p.type === 'hour')?.value ?? '00';
    const minute = parts.find((p) => p.type === 'minute')?.value ?? '00';
    return `${hour}:${minute}`;
}
function formatDateKey(date, timeZone) {
    const fmt = new Intl.DateTimeFormat('en-CA', {
        timeZone,
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
    });
    return fmt.format(date);
}
function parseHour(label) {
    const parts = label.split(':');
    const hour = parseInt(parts[0] ?? '0', 10);
    const minute = parseInt(parts[1] ?? '0', 10);
    return hour + minute / 60;
}
function conditionLabel(code, isDay = true) {
    const normalized = (code ?? '').toLowerCase();
    if (normalized.includes('thunder'))
        return 'Burza';
    if (normalized.includes('rain'))
        return 'Deszcz';
    if (normalized.includes('snow') || normalized.includes('sleet'))
        return 'Śnieg';
    if (normalized.includes('cloud') || normalized.includes('overcast')) {
        return isDay ? 'Pochmurno' : 'Pochmurna noc';
    }
    if (normalized.includes('clear'))
        return isDay ? 'Słonecznie' : 'Bezchmurnie';
    return isDay ? 'Zachmurzenie' : 'Noc';
}
function moonPhaseToFraction(value) {
    if (typeof value === 'number' && Number.isFinite(value)) {
        if (value <= 1 && value >= 0)
            return value;
        if (value <= 29.6)
            return value / 29.53;
        if (value <= 360)
            return value / 360;
        return 0;
    }
    if (typeof value === 'string') {
        const normalized = value.toLowerCase();
        const map = {
            new: 0,
            waxingcrescent: 0.125,
            firstquarter: 0.25,
            waxinggibbous: 0.375,
            full: 0.5,
            waninggibbous: 0.625,
            lastquarter: 0.75,
            thirdquarter: 0.75,
            waningcrescent: 0.875,
        };
        if (normalized in map)
            return map[normalized];
        const parsed = parseFloat(normalized);
        if (Number.isFinite(parsed))
            return parsed <= 1 ? parsed : parsed / 29.53;
    }
    return 0;
}
async function readWeatherKitJson(resp) {
    const contentType = resp.headers.get('content-type') ?? '';
    const body = await resp.text();
    const snippet = body.replace(/\s+/g, ' ').slice(0, 500);
    if (!resp.ok) {
        throw new Error(`WeatherKit error ${resp.status} ${resp.statusText}; content-type=${contentType}; body=${snippet}`);
    }
    if (!contentType.toLowerCase().includes('application/json')) {
        throw new Error(`WeatherKit returned non-JSON response; status=${resp.status}; content-type=${contentType}; body=${snippet}`);
    }
    try {
        return JSON.parse(body);
    }
    catch (error) {
        throw new Error(`WeatherKit returned invalid JSON; status=${resp.status}; content-type=${contentType}; body=${snippet}`, { cause: error });
    }
}
export async function getWeatherKitForecast(input) {
    if (!isConfigured()) {
        throw new Error('WeatherKit not configured');
    }
    const token = await getToken();
    const host = (env.WEATHERKIT_HOST ?? DEFAULT_HOST).replace(/\/+$/, '');
    const url = new URL(`${host}/api/v1/weather/pl/${input.lat}/${input.lng}`);
    url.searchParams.set('dataSets', WEATHERKIT_DATASETS);
    const resp = await fetch(url.toString(), {
        headers: {
            Authorization: `Bearer ${token}`,
        },
    });
    const data = await readWeatherKitJson(resp);
    const timeZone = resolveTimeZone(data);
    const hourlyRaw = data.forecastHourly?.hours ??
        data.forecastHourly?.forecast ??
        data.forecastHourly?.hourly ??
        [];
    const dayKey = formatDateKey(input.day, timeZone);
    const hourlyForDay = hourlyRaw.filter((h) => {
        const date = new Date(h.forecastStart ?? h.startTime ?? h.time);
        return formatDateKey(date, timeZone) === dayKey;
    });
    const hoursSource = hourlyForDay.length > 0 ? hourlyForDay : hourlyRaw;
    const astronomyDays = data.forecastAstronomy?.days ?? [];
    const astronomyDay = astronomyDays.find((d) => {
        const date = new Date(d.forecastStart ?? d.date ?? d.startTime);
        return formatDateKey(date, timeZone) === dayKey;
    }) ?? astronomyDays[0];
    const daily = data.forecastDaily?.days ?? [];
    const dayEntry = daily.find((d) => {
        const date = new Date(d.forecastStart ?? d.date ?? d.startTime);
        return formatDateKey(date, timeZone) === dayKey;
    }) ?? daily[0];
    const sunriseDate = astronomyDay?.sunrise
        ? new Date(astronomyDay.sunrise)
        : dayEntry?.sunrise
            ? new Date(dayEntry.sunrise)
            : dayEntry?.sunriseTime
                ? new Date(dayEntry.sunriseTime)
                : null;
    const sunsetDate = astronomyDay?.sunset
        ? new Date(astronomyDay.sunset)
        : dayEntry?.sunset
            ? new Date(dayEntry.sunset)
            : dayEntry?.sunsetTime
                ? new Date(dayEntry.sunsetTime)
                : null;
    const dawnDate = astronomyDay?.civilDawn
        ? new Date(astronomyDay.civilDawn)
        : dayEntry?.dawn
            ? new Date(dayEntry.dawn)
            : dayEntry?.civilDawn
                ? new Date(dayEntry.civilDawn)
                : null;
    const duskDate = astronomyDay?.civilDusk
        ? new Date(astronomyDay.civilDusk)
        : dayEntry?.dusk
            ? new Date(dayEntry.dusk)
            : dayEntry?.civilDusk
                ? new Date(dayEntry.civilDusk)
                : null;
    const sunriseLabel = sunriseDate
        ? formatHourLabel(sunriseDate, timeZone)
        : '06:00';
    const sunsetLabel = sunsetDate
        ? formatHourLabel(sunsetDate, timeZone)
        : '20:00';
    const dawnLabel = dawnDate ? formatHourLabel(dawnDate, timeZone) : '05:30';
    const duskLabel = duskDate ? formatHourLabel(duskDate, timeZone) : '20:30';
    const sunriseHour = parseHour(sunriseLabel);
    const sunsetHour = parseHour(sunsetLabel);
    const hourly = hoursSource.map((h) => {
        const hourDate = new Date(h.forecastStart ?? h.startTime ?? h.time);
        const hourLabel = formatHourLabel(hourDate, timeZone);
        const tempC = h.temperature ?? h.temp ?? h.temperatureC;
        const wind = toWindMs(h.windSpeed ?? h.windSpeed10m);
        const windDirDeg = Math.round(h.windDirection ?? h.windDirection10m ?? 0);
        const pressure = h.pressure ?? h.pressureSeaLevel ?? h.pressureHpa ?? 1013;
        const rainProb = toPercent(h.precipitationChance ?? h.rainChance ?? h.precipitationProbability);
        const rainMm = toMm(h.precipitationAmount ??
            h.precipitationIntensity ??
            h.precipitationAccumulation ??
            0);
        const humidity = toHumidityPercent(h.humidity);
        // Simple heuristic for activity score (dawn/dusk + stable pressure + moderate wind).
        const hour = parseHour(hourLabel);
        const dawnBoost = Math.exp(-Math.pow((hour - sunriseHour) / 2, 2)) * 40;
        const duskBoost = Math.exp(-Math.pow((hour - sunsetHour + 24) % 24 / 2, 2)) * 40;
        const windPenalty = Math.max(0, wind - 20) * 1.2;
        const pressureBonus = Math.max(0, 5 - Math.abs(pressure - 1015));
        const score = Math.max(5, Math.min(100, 30 + dawnBoost + duskBoost + pressureBonus - windPenalty));
        return {
            hour: hourLabel,
            score: Math.round(score),
            tempC: Math.round((tempC ?? 0) * 10) / 10,
            rainProb: Math.round(rainProb),
            rainMm,
            windKmh: wind,
            windDirDeg,
            pressureHpa: Math.round(pressure),
            humidity: Math.min(100, Math.max(0, Math.round(humidity))),
        };
    });
    const sorted = [...hourly].sort((a, b) => b.score - a.score);
    const bestWindows = sorted.slice(0, 2).map((h) => ({
        start: h.hour,
        end: `${String((parseInt(h.hour.slice(0, 2), 10) + 2) % 24).padStart(2, '0')}:00`,
    }));
    const goodWindows = sorted.slice(2, 4).map((h) => ({
        start: h.hour,
        end: `${String((parseInt(h.hour.slice(0, 2), 10) + 2) % 24).padStart(2, '0')}:00`,
    }));
    const dayScore = Math.round(hourly.reduce((s, h) => s + h.score, 0) /
        Math.max(1, hourly.length));
    const current = data.currentWeather ?? {};
    const currentTemp = Math.round(current.temperature ?? current.temp ?? 0);
    const currentFeels = Math.round((current.temperatureApparent ?? current.apparentTemperature ?? current.temperature ?? 0) * 10) /
        10;
    const currentRain = toPercent(current.precipitationChance ?? current.precipitationProbability);
    const currentHumidity = toHumidityPercent(current.humidity);
    const currentPressure = Math.round(current.pressure ?? current.pressureSeaLevel ?? 1013);
    const currentWind = toWindMs(current.windSpeed);
    const currentGust = toWindMs(current.windGust ?? current.windGustSpeed);
    const currentWindDir = Math.round(current.windDirection ?? 0);
    const currentUv = Math.max(0, Math.round(current.uvIndex ?? 0));
    const currentCondition = conditionLabel(current.conditionCode, true);
    const tempMin = dayEntry?.temperatureMin ??
        dayEntry?.temperatureLow ??
        Math.min(...hourly.map((h) => h.tempC));
    const tempMax = dayEntry?.temperatureMax ??
        dayEntry?.temperatureHigh ??
        Math.max(...hourly.map((h) => h.tempC));
    const rawIllum = astronomyDay?.moonIllumination ??
        astronomyDay?.moonIlluminationPercent ??
        dayEntry?.moonIllumination ??
        dayEntry?.moonIlluminationPercent ??
        0;
    const moonIllum = rawIllum <= 1 ? rawIllum : Math.min(1, rawIllum / 100);
    const rawPhase = astronomyDay?.moonPhase ??
        dayEntry?.moonPhase ??
        dayEntry?.moonPhaseCode ??
        dayEntry?.moonPhaseType ??
        0;
    const moonPhase = moonPhaseToFraction(rawPhase);
    const moonPhaseDeg = Math.round(moonPhase * 360 * 10) / 10;
    return {
        dateIso: dayKey,
        dayScore,
        bestWindows,
        goodWindows,
        hourly,
        weatherNow: {
            tempC: currentTemp,
            feelsLikeC: currentFeels,
            description: currentCondition,
            rainProb: Math.round(currentRain),
            humidity: currentHumidity,
            pressureHpa: currentPressure,
            uvIndex: currentUv,
            windKmh: currentWind,
            windGustKmh: currentGust,
            windDirDeg: currentWindDir,
            tempMin,
            tempMax,
        },
        sun: {
            sunrise: sunriseLabel,
            sunset: sunsetLabel,
            dawn: dawnLabel,
            dusk: duskLabel,
            dayLengthHours: sunriseDate && sunsetDate
                ? Math.round(((sunsetDate.getTime() - sunriseDate.getTime()) / 3_600_000) * 10) / 10
                : 12,
        },
        moon: {
            illuminationPct: Math.round(moonIllum * 1000) / 10,
            ageDays: Math.round(moonPhase * 29.53 * 100) / 100,
            phase: moonPhaseDeg,
            rise: astronomyDay?.moonrise
                ? formatHourLabel(new Date(astronomyDay.moonrise), timeZone)
                : dayEntry?.moonrise
                    ? formatHourLabel(new Date(dayEntry.moonrise), timeZone)
                    : dayEntry?.moonriseTime
                        ? formatHourLabel(new Date(dayEntry.moonriseTime), timeZone)
                        : '20:00',
            set: astronomyDay?.moonset
                ? formatHourLabel(new Date(astronomyDay.moonset), timeZone)
                : dayEntry?.moonset
                    ? formatHourLabel(new Date(dayEntry.moonset), timeZone)
                    : dayEntry?.moonsetTime
                        ? formatHourLabel(new Date(dayEntry.moonsetTime), timeZone)
                        : '04:00',
        },
    };
}
export function weatherKitReady() {
    return isConfigured();
}
