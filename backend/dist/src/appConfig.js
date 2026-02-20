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
        maxPostsPerDay: 5,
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
            NEW: 5,
            TRUSTED: 5,
            VERIFIED: 5,
            LIMITED: 0,
        },
        publicPostCooldownSeconds: 120,
        // First N public posts are always "pending review" for new accounts.
        firstPublicPostsPendingCount: 3,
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
