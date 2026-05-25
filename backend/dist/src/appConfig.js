// Central app configuration for points, limits, and feature flags.
export const appConfig = {
    xp: {
        catchWithPhoto: 0,
        catchBonusWithBait: 10,
        shareCatch: 25,
        spotRating: 150,
        fishDexNew: 2,
        likeMilestones: [
            { likes: 10, xp: 10 },
            { likes: 25, xp: 20 },
            { likes: 50, xp: 40 },
        ],
    },
    feed: {
        days: 3,
        pageSize: 20,
        reportHideThreshold: 3,
        // Legacy cap for /api/feed POST. Real cap is based on user trust level (see trust.dailyPublicPostCap).
        maxPostsPerDay: 30,
    },
    sessions: {
        maxSpeciesCountedPerDay: 3,
        maxQuickQuantityPerRequest: 30,
        maxQuickQuantityPerMinute: 80,
        maxQuickQuantityPerFishPerSession: 300,
    },
    waters: {
        maxSavedPerUser: 9999,
        namesPageSize: 60,
    },
    trust: {
        // Public posts/day per trust level.
        dailyPublicPostCap: {
            NEW: 30,
            TRUSTED: 30,
            VERIFIED: 30,
            LIMITED: 0,
        },
        publicPostCooldownSeconds: 0,
        // MVP/test build: public catches should appear immediately; moderation is report/admin based.
        firstPublicPostsPendingCount: 0,
        // Used only for automatic trust promotion (MVP).
        minAccountAgeDaysForTrusted: 3,
        requiredCleanPublicPostsForTrusted: 5,
        // Freshness window for camera-only public posts (server enforcement).
        maxCaptureAgeSeconds: 10 * 60,
        // Allow small client clock drift; reject timestamps too far in the future.
        maxCaptureFutureSkewSeconds: 90,
        // Auto-publish pending posts after this delay (author-only status in history).
        pendingAutoPublishSeconds: 45,
    },
};
