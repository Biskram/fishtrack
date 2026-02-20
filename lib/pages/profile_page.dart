// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/constants.dart';
import '../utils/app_config.dart';
import '../services/app_state.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/xp_badge.dart';
import '../ui/app_theme.dart';
import 'settings_page.dart';
import 'friends_search_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final biggest = state.getBiggestByLength();
    final heaviest = state.getHeaviestByWeight();
    final mostCaught = state.mostCaughtSpecies;
    final topPosts = List.of(state.userPosts)
      ..sort((a, b) => b.likes.compareTo(a.likes));
    final totalLikes = state.userPosts.fold<int>(0, (s, p) => s + p.likes);

    int streakDays() {
      DateTime dayKey(DateTime d) => DateTime(d.year, d.month, d.day);
      final days = <DateTime>{};
      for (final c in state.catches) {
        days.add(dayKey(c.createdAt));
      }
      var streak = 0;
      var cursor = dayKey(DateTime.now());
      while (days.contains(cursor)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }
      return streak;
    }

    final sections = <Widget>[
      AppGradientCard(
        backgroundColor: AppColors.accentBlue,
        borderColor: null,
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: const Icon(Icons.person, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.username,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.email.isEmpty ? state.region : state.email,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            XPBadge(xp: state.xp),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _LevelCard(state: state),
      const SizedBox(height: 14),
      Text(
        'Twoje rekordy',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _RecordTile(
              title: 'Najdłuższa',
              value: biggest == null ? '—' : '${biggest.fish}\n${biggest.lengthCm} cm',
              asset: 'Puchar.png',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _RecordTile(
              title: 'Najcięższa',
              value: heaviest == null ? '—' : '${heaviest.fish}\n${heaviest.weightKg} kg',
              asset: 'Puchar.png',
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (mostCaught != null)
        AppGradientCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.set_meal_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Najczęściej łowiona',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                mostCaught,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: Text(
              'Najpopularniejsze zdjęcia',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
          if (topPosts.isNotEmpty)
            GestureDetector(
              onTap: () => Share.share(
                'Sprawdź mój profil w FishTrack: ${state.username}',
              ),
              child: Text(
                'Udostępnij',
                style: TextStyle(
                  color: AppColors.primary.withValues(alpha: 0.95),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      if (topPosts.isEmpty)
        const AppGradientCard(
          child: Text(
            'Brak udostępnionych zdjęć.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        )
      else
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: topPosts.length.clamp(0, 8),
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final p = topPosts[i];
              return ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image(
                    image: appThumbnailProvider(p.imageUrl, maxWidth: 320),
                    fit: BoxFit.cover,
                  ),
                ),
              );
            },
          ),
        ),
      const SizedBox(height: 12),
      AppGradientCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aktywność',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 10),
            _ActivityRow(
              icon: Icons.public_rounded,
              title: 'Udostępnione posty',
              subtitle: 'Publiczne zdjęcia',
              value: '${state.userPosts.length}',
            ),
            const SizedBox(height: 10),
            _ActivityRow(
              icon: Icons.favorite_rounded,
              title: 'Łączna liczba like',
              subtitle: 'Na wszystkich postach',
              value: '$totalLikes',
            ),
            const SizedBox(height: 10),
            _ActivityRow(
              icon: Icons.calendar_month_rounded,
              title: 'Seria wędkowania',
              subtitle: 'Kolejne dni',
              value: '${streakDays()} dni',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppGradientCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: AppGradientButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FriendsSearchPage()),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search, size: 18),
                    SizedBox(width: 10),
                    Text('Znajomi'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppGradientButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.settings, size: 18),
                    SizedBox(width: 10),
                    Text('Ustawienia'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF061A3A).withValues(alpha: 0.45),
              AppColors.background,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: sections
              .animate(interval: 70.ms)
              .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;

  const _ActivityRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Icon(icon, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _StatsCard extends StatelessWidget {
  final int totalFish;
  final int totalSpecies;
  final String? biggest;
  final String? heaviest;
  final int shares;
  final int sessions;
  final int posts;
  final String? mostCaught;

  const _StatsCard({
    required this.totalFish,
    required this.totalSpecies,
    required this.biggest,
    required this.heaviest,
    required this.shares,
    required this.sessions,
    required this.posts,
    required this.mostCaught,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Złowione ryby', '$totalFish'),
      ('Gatunki', '$totalSpecies'),
      ('Sesje', '$sessions'),
      ('Posty', '$posts'),
    ];

    return AppGradientCard(
      backgroundColor: AppColors.accentBlue,
      borderColor: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Statystyki',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final it in items) _MiniStat(label: it.$1, value: it.$2),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Rekordy',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _RecordTile(
                  title: 'Najdłuższa',
                  value: biggest ?? '—',
                  asset: 'Puchar.png',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RecordTile(
                  title: 'Najcięższa',
                  value: heaviest ?? '—',
                  asset: 'Puchar.png',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (mostCaught != null)
            Text(
              'Najczęściej: $mostCaught',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
            ),
          Text(
            'Udostępnienia: $shares',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
          ),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  final String title;
  final String value;
  final String asset;

  const _RecordTile({
    required this.title,
    required this.value,
    required this.asset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Image.asset(asset, width: 26, height: 26, fit: BoxFit.contain),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgesCard extends StatelessWidget {
  const _BadgesCard();

  @override
  Widget build(BuildContext context) {
    const badges = ['Początkujący', 'Wędkarz', 'Gruba Ryba'];
    return AppGradientCard(
      backgroundColor: AppColors.accentBlue,
      borderColor: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Odznaki',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final b in badges)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(
                    b,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionsCard extends StatelessWidget {
  final VoidCallback onSearch;
  final VoidCallback onShare;
  final VoidCallback onSettings;

  const _ActionsCard({
    required this.onSearch,
    required this.onShare,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return AppGradientCard(
      backgroundColor: AppColors.accentBlue,
      borderColor: null,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: _ActionTile(
              icon: Icons.person_search,
              label: 'Znajdź wędkarzy',
              onTap: onSearch,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionTile(
              icon: Icons.share_outlined,
              label: 'Udostępnij profil',
              onTap: onShare,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionTile(
              icon: Icons.settings_outlined,
              label: 'Ustawienia',
              onTap: onSettings,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(icon, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Text(
        '$label • $value',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.92),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final AppState state;

  const _LevelCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final xp = state.xp;
    final level = AppConfig.levelForXp(xp);
    final current = AppConfig.currentLevel(xp);
    final next = AppConfig.nextLevel(xp);
    final progress = AppConfig.progressToNext(xp);
    final nextXp = next?.minXp ?? current.minXp;

    final badge = _LevelBadgeData.fromLevel(level);

    return AppGradientCard(
      onTap: () => _openDetails(context, level, xp),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LevelBadge(data: badge, size: 120),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      current.name,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Level $level • XP $xp / $nextXp',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 12),
          _LevelProgressBar(progress: progress),
          const SizedBox(height: 6),
          Text(
            next == null
                ? 'Maksymalny poziom'
                : 'Do następnego: ${next.minXp - xp} XP',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(BuildContext context, int level, int xp) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Rangi i XP',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _LevelSummary(level: level, xp: xp),
              const SizedBox(height: 16),
              Text(
                'Wszystkie poziomy',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              ...AppConfig.levels.asMap().entries.map((e) {
                final idx = e.key + 1;
                final isActive = idx == level;
                final badge = _LevelBadgeData.fromLevel(idx);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.surface2 : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isActive
                            ? AppColors.primary.withValues(alpha: 0.5)
                            : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      children: [
                        _LevelBadge(data: badge, size: 110),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            e.value.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isActive
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${e.value.minXp} XP',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 4),
              Text(
                'Za co są punkty',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              _XpRule(
                title: 'Udostępnienie zdjęcia w społeczności',
                value: '+${AppConfig.xpShareCatch} XP',
                note: '1× dziennie • tylko zdjęcie z aplikacji',
              ),
              _XpRule(
                title: 'Nowy gatunek w FishDex',
                value: '+${AppConfig.xpFishDexNew} XP',
                note: 'pierwszy raz w życiu',
              ),
              _XpRule(
                title: 'Popularne zdjęcie',
                value:
                    '+${AppConfig.likeMilestone10}/${AppConfig.likeMilestone25}/${AppConfig.likeMilestone50} XP',
                note: 'progi 10/25/50 lajków (raz na próg)',
              ),
              _XpRule(
                title: 'Ocena miejscówki po 3 dniach',
                value: '+${AppConfig.xpSpotRating} XP',
                note: 'raz na miejscówkę',
              ),
              _XpRule(
                title: '„Na co wzięło” (1. ryba gatunku dnia)',
                value: '+${AppConfig.xpCatchBonusWithBait} XP',
                note: 'max 3 gatunki dziennie • tylko publiczne miejscówki',
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}

class _LevelSummary extends StatelessWidget {
  final int level;
  final int xp;
  const _LevelSummary({required this.level, required this.xp});

  @override
  Widget build(BuildContext context) {
    final current = AppConfig.currentLevel(xp);
    final next = AppConfig.nextLevel(xp);
    final progress = AppConfig.progressToNext(xp);
    final badge = _LevelBadgeData.fromLevel(level);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          _LevelBadge(data: badge, size: 140),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.name,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                _LevelProgressBar(progress: progress),
                const SizedBox(height: 6),
                Text(
                  next == null
                      ? 'Maksymalny poziom'
                      : 'Do następnego: ${next.minXp - xp} XP',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _XpRule extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  const _XpRule({required this.title, required this.value, required this.note});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.bolt, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  note,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _LevelProgressBar extends StatelessWidget {
  final double progress;
  const _LevelProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 8,
        child: Stack(
          children: [
            Positioned.fill(child: Container(color: AppColors.surface)),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppGradients.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelBadgeData {
  final String asset;
  final LinearGradient gradient;
  const _LevelBadgeData({required this.asset, required this.gradient});

  static _LevelBadgeData fromLevel(int level) {
    if (level <= 1) {
      return const _LevelBadgeData(
        asset: 'Level1.png',
        gradient: LinearGradient(
          colors: [Color(0xFF4B5563), Color(0xFF1F2937)],
        ),
      );
    }
    if (level == 2) {
      return const _LevelBadgeData(
        asset: 'Level2.png',
        gradient: LinearGradient(
          colors: [AppColors.accentBlueDeep, AppColors.accentBlueDark],
        ),
      );
    }
    if (level == 3) {
      return const _LevelBadgeData(
        asset: 'Level3.png',
        gradient: LinearGradient(
          colors: [AppColors.accentBlueDark, AppColors.accentBlue],
        ),
      );
    }
    if (level == 4) {
      return const _LevelBadgeData(
        asset: 'Level4.png',
        gradient: LinearGradient(
          colors: [AppColors.accentBlue, AppColors.primary],
        ),
      );
    }
    if (level == 5) {
      return const _LevelBadgeData(
        asset: 'Level5.png',
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.accentBlue],
        ),
      );
    }
    if (level == 6) {
      return const _LevelBadgeData(
        asset: 'Level6.png',
        gradient: LinearGradient(
          colors: [AppColors.accentBlueDeep, AppColors.accentBlue],
        ),
      );
    }
    return const _LevelBadgeData(
      asset: 'Level7.png',
      gradient: LinearGradient(
        colors: [AppColors.accentBlueDeep, AppColors.primary],
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final _LevelBadgeData data;
  final double size;
  const _LevelBadge({required this.data, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        data.asset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.emoji_events, color: Colors.white),
      ),
    );
  }
}
