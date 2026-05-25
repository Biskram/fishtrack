// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../models/public_profile.dart';
import '../services/api_service.dart';
import '../utils/app_config.dart';
import '../utils/constants.dart';
import '../ui/app_theme.dart';
import '../widgets/app_gradient_card.dart';
import '../utils/image_providers.dart';

class PublicProfilePage extends StatefulWidget {
  final String userId;

  const PublicProfilePage({super.key, required this.userId});

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  final ApiService _api = ApiService();
  late Future<PublicUserProfile> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.getPublicProfile(widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Scaffold(
      backgroundColor: chrome.pageBackground,
      appBar: AppBar(title: const Text('Profil wędkarza')),
      body: FutureBuilder<PublicUserProfile>(
        future: _future,
        builder: (context, snapshot) {
          final chrome = context.chrome;
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData) {
            return Center(
              child: Text(
                'Nie udało się pobrać profilu.',
                style: TextStyle(color: chrome.mutedText),
              ),
            );
          }
          final profile = snapshot.data!;
          final level = AppConfig.currentLevel(profile.xp).name;
          final levelIndex = AppConfig.levelForXp(profile.xp);
          final progress = AppConfig.progressToNext(profile.xp);
          final nextLevel = AppConfig.nextLevel(profile.xp);

          return Container(
            color: chrome.pageBackground,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
              AppGradientCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: chrome.cardBackgroundAlt,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: chrome.cardBorder,
                        ),
                      ),
                      child: const Icon(LucideIcons.userRound, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.username,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            level,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _LevelProgressBar(progress: progress),
                          if (nextLevel != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Do następnego: ${nextLevel.minXp - profile.xp} XP',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    _LevelBadge(level: levelIndex, size: 120),
                    _XpChip(xp: profile.xp),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (profile.favoriteSpots.isNotEmpty) ...[
                AppGradientCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ulubione miejscówki',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      for (final s in profile.favoriteSpots)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                '${s.sessions} sesji',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
                if (profile.publicRecord != null) ...[
                AppGradientCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ogólny rekord',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if ((profile.publicRecord!.photoUrl ?? '').isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image(
                                image: appImageProvider(
                                  profile.publicRecord!.photoUrl!,
                                ),
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 72,
                                  height: 72,
                                  color: chrome.cardBackgroundAlt,
                                  alignment: Alignment.center,
                                  child: Icon(
                                    LucideIcons.imageOff,
                                    color: chrome.mutedText,
                                  ),
                                ),
                              ),
                            )
                          else
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: chrome.cardBackgroundAlt,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(LucideIcons.trophy, color: Colors.white),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.publicRecord!.fish,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (profile.publicRecord!.lengthCm != null)
                                      _StatPill(
                                        label: 'Długość',
                                        value:
                                            '${profile.publicRecord!.lengthCm} cm',
                                      ),
                                    if (profile.publicRecord!.weightKg != null)
                                      _StatPill(
                                        label: 'Waga',
                                        value:
                                            '${profile.publicRecord!.weightKg!.toStringAsFixed(1)} kg',
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (profile.publicFishDex.isNotEmpty) ...[
                Text(
                  'FishDex (publiczne)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pokazujemy tylko zdjęcia udostępnione w społeczności.',
                  style: TextStyle(color: chrome.mutedText, fontSize: 12),
                ),
                const SizedBox(height: 8),
                for (final g in profile.publicFishDex) ...[
                  AppGradientCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${g.fish} • ${g.count}x',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            if (g.bestLengthCm != null)
                              _StatPill(
                                label: 'Długość',
                                value: '${g.bestLengthCm} cm',
                              ),
                            if (g.bestWeightKg != null)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _StatPill(
                                  label: 'Waga',
                                  value:
                                      '${g.bestWeightKg!.toStringAsFixed(1)} kg',
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (g.heroPhotoUrl.isNotEmpty)
                          Builder(
                            builder: (context) {
                              final hero = _heroForGroup(g);
                              return GestureDetector(
                                onTap: hero == null
                                    ? null
                                    : () => _openPublicPhoto(context, hero),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: AspectRatio(
                                    aspectRatio: 1.6,
                                    child: Image(
                                      image: appImageProvider(g.heroPhotoUrl),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: chrome.cardBackgroundAlt,
                                        alignment: Alignment.center,
                                        child: Icon(
                                          LucideIcons.imageOff,
                                          color: chrome.mutedText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        if (g.heroPhotoUrl.isEmpty)
                          Container(
                            height: 120,
                            decoration: BoxDecoration(
                              color: chrome.cardBackgroundAlt,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Brak publicznego zdjęcia',
                              style: TextStyle(color: chrome.mutedText),
                            ),
                          ),
                        if (g.photos.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 70,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: g.photos.length.clamp(0, 6),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final p = g.photos[i];
                                return GestureDetector(
                                  onTap: () => _openPublicPhoto(context, p),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: AspectRatio(
                                      aspectRatio: 1,
                                      child: Image(
                                        image: appImageProvider(p.photoUrl),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            Container(
                                              color: chrome.cardBackgroundAlt,
                                              alignment: Alignment.center,
                                              child: Icon(
                                                LucideIcons.imageOff,
                                                color: chrome.mutedText,
                                              ),
                                            ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        if (g.photos.isEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Brak publicznych zdjęć tego gatunku.',
                            style: TextStyle(color: chrome.mutedText),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              if (profile.publicFishDex.isEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Brak publicznych zdjęć użytkownika.',
                  style: TextStyle(color: chrome.mutedText),
                ),
              ],
            ],
            ),
          );
        },
      ),
    );
  }

  void _openPublicPhoto(BuildContext context, PublicFishPhoto p) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: AppGradientCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: InteractiveViewer(
                    child: Image(
                      image: appImageProvider(p.photoUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: context.chrome.cardBackgroundAlt,
                        alignment: Alignment.center,
                        child: Icon(
                          LucideIcons.imageOff,
                          color: context.chrome.mutedText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.spotName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    _dateLabel(p.createdAt),
                    style: TextStyle(
                      color: context.chrome.mutedText,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (p.lengthCm != null)
                    _StatPill(label: 'Długość', value: '${p.lengthCm} cm'),
                  if (p.weightKg != null)
                    _StatPill(
                      label: 'Waga',
                      value: '${p.weightKg!.toStringAsFixed(1)} kg',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  PublicFishPhoto? _heroForGroup(PublicFishDexGroup g) {
    if (g.photos.isEmpty || g.heroPhotoUrl.isEmpty) return null;
    for (final p in g.photos) {
      if (p.photoUrl == g.heroPhotoUrl) {
        return p;
      }
    }
    return g.photos.first;
  }

  String _dateLabel(DateTime dt) {
    final d = DateTime(dt.year, dt.month, dt.day);
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
  }
}

class _LevelBadge extends StatelessWidget {
  final int level;
  final double size;

  const _LevelBadge({required this.level, required this.size});

  @override
  Widget build(BuildContext context) {
    final asset = 'Level${level.clamp(1, 7)}.png';
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(LucideIcons.trophy, color: Colors.white),
      ),
    );
  }
}

class _LevelProgressBar extends StatelessWidget {
  final double progress;
  const _LevelProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 8,
        child: Stack(
          children: [
            Positioned.fill(child: Container(color: chrome.cardBackgroundAlt)),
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

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chrome.subtleSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: chrome.subtleSurfaceBorder),
      ),
      child: Text(
        '$label • $value',
        style: TextStyle(
          color: chrome.mutedText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;

  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _XpChip extends StatelessWidget {
  final int xp;

  const _XpChip({required this.xp});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chrome.primaryAccent.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: chrome.primaryAccent.withValues(alpha: 0.45)),
      ),
      child: Text(
        '$xp XP',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
