// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/constants.dart';
import '../utils/app_config.dart';
import '../services/app_state.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import '../ui/app_theme.dart';
import 'settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final chrome = context.chrome;
    final recentPhotos = state.catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .take(3)
        .toList(growable: false);

    final sections = <Widget>[
      _LevelCard(state: state),
      const SizedBox(height: 14),
      Text(
        'Ostatnie zdjęcia',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
      ),
      const SizedBox(height: 10),
      Row(
        children: List.generate(3, (index) {
          final photo = index < recentPhotos.length ? recentPhotos[index] : null;
          final spotName = photo == null
              ? null
              : state.sessions
                  .where((session) => session.id == photo.sessionId)
                  .map((session) => session.spot.name)
                  .cast<String?>()
                  .firstOrNull;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index == 2 ? 0 : 10),
              child: photo == null
                  ? const _EmptyPhotoSlot()
                  : _RecentPhotoTile(
                      catchEntry: photo,
                      spotName: spotName ?? 'Miejscówka',
                    ),
            ),
          );
        }),
      ),
      const SizedBox(height: 12),
      AppGradientCard(
        gradient: LinearGradient(
          colors: [
            chrome.cardBackgroundAlt,
            chrome.cardBackground,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderColor: Colors.white.withValues(alpha: 0.08),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: AppGradientButton(
                onPressed: () => Share.share(
                  'Sprawdź mój profil w FishTrack: ${state.username}',
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.share2, size: 18),
                    SizedBox(width: 10),
                    Text('Udostępnij profil'),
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
                    Icon(LucideIcons.settings, size: 18),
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
      backgroundColor: context.chrome.pageBackground,
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: Container(
        color: context.chrome.pageBackground,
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

class _RecentPhotoTile extends StatelessWidget {
  final CaughtFish catchEntry;
  final String spotName;

  const _RecentPhotoTile({
    required this.catchEntry,
    required this.spotName,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = (catchEntry.photoUrl ?? '').trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          showDialog<void>(
            context: context,
            builder: (_) => _ProfileCatchPhotoDialog(
              catchEntry: catchEntry,
              spotName: spotName,
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 0.82,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(
                  image: appThumbnailProvider(imageUrl, maxWidth: 480),
                  fit: BoxFit.cover,
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.34),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            catchEntry.fish,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          LucideIcons.expand,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPhotoSlot extends StatelessWidget {
  const _EmptyPhotoSlot();

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return AspectRatio(
      aspectRatio: 0.82,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              chrome.cardBackgroundAlt,
              chrome.cardBackground,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.imageOff,
              color: chrome.primaryAccentStrong.withValues(alpha: 0.88),
              size: 22,
            ),
            const SizedBox(height: 10),
            Text(
              'Brak zdjęcia',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCatchPhotoDialog extends StatelessWidget {
  final CaughtFish catchEntry;
  final String spotName;

  const _ProfileCatchPhotoDialog({
    required this.catchEntry,
    required this.spotName,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final imageUrl = (catchEntry.photoUrl ?? '').trim();
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              chrome.cardBackgroundAlt,
              chrome.cardBackground,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.24),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: AspectRatio(
                aspectRatio: 0.92,
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Image(
                    image: appImageProvider(imageUrl),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          catchEntry.fish,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: chrome.primaryAccentStrong.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: chrome.primaryAccentStrong.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Text(
                          catchEntry.method,
                          style: TextStyle(
                            color: chrome.primaryAccentStrong,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Column(
                      children: [
                        _ProfilePhotoInfoRow(
                          icon: LucideIcons.mapPin,
                          label: 'Miejscówka',
                          value: spotName,
                        ),
                        _ProfilePhotoInfoRow(
                          icon: LucideIcons.calendarDays,
                          label: 'Dzień',
                          value: _profileCatchDateLabel(catchEntry.createdAt),
                        ),
                        if ((catchEntry.baitType ?? '').trim().isNotEmpty)
                          _ProfilePhotoInfoRow(
                            icon: LucideIcons.fish,
                            label: 'Przynęta',
                            value: catchEntry.baitType!.trim(),
                          ),
                        if ((catchEntry.baitColor ?? '').trim().isNotEmpty)
                          _ProfilePhotoInfoRow(
                            icon: LucideIcons.palette,
                            label: 'Szczegóły',
                            value: catchEntry.baitColor!.trim(),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _ProfilePhotoMetric(
                        label: 'Długość',
                        value: catchEntry.lengthCm == null
                            ? 'Brak danych'
                            : '${catchEntry.lengthCm} cm',
                      ),
                      _ProfilePhotoMetric(
                        label: 'Waga',
                        value: catchEntry.weightKg == null
                            ? 'Brak danych'
                            : '${catchEntry.weightKg!.toStringAsFixed(1)} kg',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: AppGradientButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Zamknij'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePhotoInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfilePhotoInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: chrome.primaryAccentStrong),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.62),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePhotoMetric extends StatelessWidget {
  final String label;
  final String value;

  const _ProfilePhotoMetric({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: chrome.primaryAccentStrong.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: chrome.primaryAccentStrong.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

String _profileCatchDateLabel(DateTime date) {
  final d = date.toLocal();
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  final year = d.year.toString();
  return '$day.$month.$year';
}

class _ProfileStatsStrip extends StatelessWidget {
  final int totalFish;
  final int totalSpecies;
  final int totalLikes;

  const _ProfileStatsStrip({
    required this.totalFish,
    required this.totalSpecies,
    required this.totalLikes,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return AppGradientCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: _ProfileStat(
              icon: LucideIcons.fish,
              label: 'Ryby',
              value: '$totalFish',
              color: chrome.primaryAccentStrong,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ProfileStat(
              icon: LucideIcons.badgeCheck,
              label: 'Gatunki',
              value: '$totalSpecies',
              color: const Color(0xFF34D399),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ProfileStat(
              icon: LucideIcons.heart,
              label: 'Like',
              value: '$totalLikes',
              color: const Color(0xFFFF7AAE),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ProfileStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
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
    final chrome = context.chrome;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: chrome.cardBorder),
          ),
          child: Icon(icon, color: chrome.primaryAccent),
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
                  color: chrome.mutedText,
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
      gradient: const LinearGradient(
        colors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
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
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            chrome.cardBackgroundAlt,
            chrome.cardBackground,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(5),
            child: Image.asset(asset, fit: BoxFit.contain),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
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
      gradient: const LinearGradient(
        colors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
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
    final chrome = context.chrome;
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
                child: Icon(icon, color: chrome.primaryAccentStrong),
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
      gradient: LinearGradient(
        colors: [
          const Color(0xFF223359),
          context.chrome.cardBackgroundAlt,
          context.chrome.cardBackground,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: Colors.white.withValues(alpha: 0.08),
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Level $level • XP $xp / $nextXp',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
              // keep a standard chevron; the icon accent is elsewhere
            ],
          ),
          const SizedBox(height: 12),
          _LevelProgressBar(progress: progress),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.sparkles,
                  size: 16,
                  color: context.chrome.primaryAccentStrong,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    next == null
                        ? 'Maksymalny poziom'
                        : 'Do następnego: ${next.minXp - xp} XP',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(BuildContext context, int level, int xp) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.chrome.cardBackgroundAlt,
      showDragHandle: true,
      builder: (context) {
        final chrome = context.chrome;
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
                      color: isActive ? chrome.cardBackground : chrome.cardBackgroundAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isActive
                            ? chrome.primaryAccent.withValues(alpha: 0.45)
                            : chrome.cardBorder,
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
                                  : Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '${e.value.minXp} XP',
                          style: TextStyle(
                            color: chrome.mutedText,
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
    final chrome = context.chrome;
    final current = AppConfig.currentLevel(xp);
    final next = AppConfig.nextLevel(xp);
    final progress = AppConfig.progressToNext(xp);
    final badge = _LevelBadgeData.fromLevel(level);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: chrome.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: chrome.cardBorder),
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
                    color: Colors.white70,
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
    final chrome = context.chrome;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.zap, size: 18, color: chrome.primaryAccent),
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
                  style: TextStyle(
                    color: chrome.mutedText,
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
            const Icon(LucideIcons.trophy, color: Colors.white),
      ),
    );
  }
}
