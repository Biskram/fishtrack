import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/app_state.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';

class SessionSummaryPage extends StatelessWidget {
  final EndSessionResult result;

  const SessionSummaryPage({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final catches = result.catches;

    final photos = catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);

    final fishCounts = <String, int>{};
    for (final c in catches) {
      fishCounts.update(c.fish, (v) => v + c.quantity, ifAbsent: () => c.quantity);
    }

    final totalCaught = catches.fold<int>(0, (sum, c) => sum + c.quantity);

    final bestLength = catches
        .where((c) => c.lengthCm != null)
        .fold<CaughtFish?>(null, (best, c) {
          if (best == null) return c;
          return (c.lengthCm ?? 0) > (best.lengthCm ?? 0) ? c : best;
        });

    final bestWeight = catches
        .where((c) => c.weightKg != null)
        .fold<CaughtFish?>(null, (best, c) {
          if (best == null) return c;
          return (c.weightKg ?? 0) > (best.weightKg ?? 0) ? c : best;
        });

    String fmtDate(DateTime d) {
      const months = [
        'stycznia',
        'lutego',
        'marca',
        'kwietnia',
        'maja',
        'czerwca',
        'lipca',
        'sierpnia',
        'września',
        'października',
        'listopada',
        'grudnia',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }

    String fmtDuration() {
      final end = result.session.endedAt ?? DateTime.now();
      final dur = end.difference(result.session.startedAt);
      final h = dur.inHours;
      final m = dur.inMinutes.remainder(60);
      if (h <= 0) return '$m min';
      return '${h}h ${m}m';
    }

    String? headerUrl;
    for (final c in photos) {
      final u = (c.photoUrl ?? '').trim();
      if (u.isEmpty) continue;
      headerUrl = u;
      break;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Szczegóły sesji')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _SessionHeaderCard(
            spotName: result.session.spot.name,
            method: result.session.method,
            dateLabel: fmtDate(result.session.startedAt),
            durationLabel: fmtDuration(),
            headerUrl: headerUrl,
          ),
          const SizedBox(height: 12),
          AppGradientCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Podsumowanie',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                    if (result.xpGained > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '+${result.xpGained} XP',
                          style: TextStyle(
                            color: AppColors.primary.withValues(alpha: 0.98),
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Złowione',
                        value: '$totalCaught',
                        icon: Icons.catching_pokemon_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Gatunki',
                        value: '${fishCounts.length}',
                        icon: Icons.widgets_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Największa',
                        value: bestLength == null
                            ? '—'
                            : '${bestLength.fish} ${bestLength.lengthCm}cm',
                        icon: Icons.straighten_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Najcięższa',
                        value: bestWeight == null
                            ? '—'
                            : '${bestWeight.fish} ${bestWeight.weightKg}kg',
                        icon: Icons.scale_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppGradientCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Złowione okazy',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 10),
                if (catches.isEmpty)
                  const Text(
                    'Brak wpisów w tej sesji.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  for (final c in catches.take(24)) ...[
                    _CatchRow(catchEntry: c),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ]
            .animate(interval: 70.ms)
            .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class _SessionHeaderCard extends StatelessWidget {
  final String spotName;
  final String method;
  final String dateLabel;
  final String durationLabel;
  final String? headerUrl;

  const _SessionHeaderCard({
    required this.spotName,
    required this.method,
    required this.dateLabel,
    required this.durationLabel,
    required this.headerUrl,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          SizedBox(
            height: 220,
            width: double.infinity,
            child: headerUrl == null
                ? Container(
                    color: AppColors.surface2,
                    child: Center(
                      child: Icon(
                        Icons.photo,
                        size: 56,
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                  )
                : Image(image: appImageProvider(headerUrl!), fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.00),
                    Colors.black.withValues(alpha: 0.60),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            top: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
              ),
              child: Text(
                method.isEmpty ? '—' : method,
                style: TextStyle(
                  color: AppColors.primary.withValues(alpha: 0.98),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spotName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.80),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dateLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.80),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      durationLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary.withValues(alpha: 0.9)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _CatchRow extends StatelessWidget {
  final CaughtFish catchEntry;

  const _CatchRow({required this.catchEntry});

  @override
  Widget build(BuildContext context) {
    final url = (catchEntry.photoUrl ?? '').trim();
    final hasPhoto = url.isNotEmpty;

    final status = catchEntry.publishStatus == 'PUBLISHED'
        ? '🌍'
        : catchEntry.publishStatus == 'PENDING'
            ? '⏳'
            : '🔒';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          if (hasPhoto)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image(
                image: appThumbnailProvider(url, maxWidth: 320),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.photo,
                color: Colors.white.withValues(alpha: 0.20),
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(status),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        catchEntry.fish,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (catchEntry.lengthCm != null)
                      Text(
                        '${catchEntry.lengthCm} cm',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (catchEntry.weightKg != null) '${catchEntry.weightKg} kg',
                    if (catchEntry.baitType != null) 'przynęta: ${catchEntry.baitType}',
                    if (catchEntry.baitColor != null) 'kolor: ${catchEntry.baitColor}',
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.70),
                    fontWeight: FontWeight.w700,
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
