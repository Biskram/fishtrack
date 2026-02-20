class AppConfig {
  static const xpCatchWithPhoto = 0;
  static const xpCatchBonusWithBait = 10;
  static const xpShareCatch = 25;
  static const xpSpotRating = 150;
  static const xpFishDexNew = 2;

  static const likeMilestone10 = 10;
  static const likeMilestone25 = 20;
  static const likeMilestone50 = 40;

  static const maxSpeciesCountedPerDay = 3;
  static const feedPageSize = 20;
  static const feedDays = 3;
  static const feedPopularMinLikes = 15;
  static const reportHideThreshold = 3;
  static const feedMaxPostsPerDay = 5;
  static const activityDailyLimit = 1;
  static const activityLimitEnabled = false;

  static const levels = <LevelDef>[
    LevelDef(name: 'Płotka', minXp: 0),
    LevelDef(name: 'Wędkarz Nowicjusz', minXp: 250),
    LevelDef(name: 'Wędkarz', minXp: 700),
    LevelDef(name: 'Zaawansowany Wędkarz', minXp: 2000),
    LevelDef(name: 'Pasjonat', minXp: 4500),
    LevelDef(name: 'Gruba Ryba', minXp: 9000),
    LevelDef(name: 'Sum Olimpijczyk', minXp: 16000),
  ];

  static int levelForXp(int xp) {
    var level = 1;
    for (var i = 0; i < levels.length; i++) {
      if (xp >= levels[i].minXp) level = i + 1;
    }
    return level;
  }

  static LevelDef currentLevel(int xp) => levels[levelForXp(xp) - 1];

  static LevelDef? nextLevel(int xp) {
    final idx = levelForXp(xp);
    if (idx >= levels.length) return null;
    return levels[idx];
  }

  static double progressToNext(int xp) {
    final current = currentLevel(xp);
    final next = nextLevel(xp);
    if (next == null) return 1;
    final span = next.minXp - current.minXp;
    if (span <= 0) return 1;
    return ((xp - current.minXp) / span).clamp(0.0, 1.0);
  }
}

class LevelDef {
  final String name;
  final int minXp;

  const LevelDef({required this.name, required this.minXp});
}
