import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_state.dart';
import '../ui/app_theme.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';

class SessionSummaryPage extends StatelessWidget {
  final EndSessionResult result;

  const SessionSummaryPage({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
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
            dateLabel: fmtDate(result.session.startedAt),
            headerUrl: headerUrl,
          ),
          const SizedBox(height: 12),
          AppGradientCard(
            backgroundColor: chrome.cardBackground,
            borderColor: chrome.cardBorder,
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
                            color: chrome.primaryAccentStrong,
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
                        icon: LucideIcons.fish,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Gatunki',
                        value: '${fishCounts.length}',
                        icon: LucideIcons.layers,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SpeciesWrap(speciesCounts: fishCounts),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Największa',
                        value: bestLength == null
                            ? '—'
                            : '${bestLength.fish} ${bestLength.lengthCm} cm',
                        icon: LucideIcons.ruler,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Najcięższa',
                        value: bestWeight == null
                            ? '—'
                            : '${bestWeight.fish} ${bestWeight.weightKg} kg',
                        icon: LucideIcons.scale,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppGradientCard(
            backgroundColor: chrome.cardBackground,
            borderColor: chrome.cardBorder,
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
                  Text(
                    'Brak wpisów w tej sesji.',
                    style: TextStyle(color: chrome.mutedText),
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
  final String dateLabel;
  final String? headerUrl;

  const _SessionHeaderCard({
    required this.spotName,
    required this.dateLabel,
    required this.headerUrl,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          SizedBox(
            height: 220,
            width: double.infinity,
            child: headerUrl == null
                ? Container(
                    color: chrome.cardBackgroundAlt,
                    child: Center(
                      child: Icon(
                        LucideIcons.image,
                        size: 56,
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: () => _openPhotoViewer(context, headerUrl!),
                    child: Image(
                      image: appImageProvider(headerUrl!),
                      fit: BoxFit.cover,
                    ),
                  ),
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
                      LucideIcons.calendarDays,
                      size: 14,
                      color: chrome.primaryAccentStrong,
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
                  ],
                ),
              ],
            ),
          ),
          if (headerUrl != null)
            Positioned(
              right: 14,
              top: 14,
              child: _PhotoActionPill(
                icon: LucideIcons.expand,
                label: 'Zdjęcie',
                onTap: () => _openPhotoViewer(context, headerUrl!),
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
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF7AA4FF).withValues(alpha: 0.18),
            const Color(0xFF6B95FF).withValues(alpha: 0.10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: const Color(0xFF131C2E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: chrome.primaryAccentStrong),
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
    final chrome = context.chrome;
    final url = (catchEntry.photoUrl ?? '').trim();
    final hasPhoto = url.isNotEmpty;
    final details = <String>[
      if (catchEntry.weightKg != null) '${catchEntry.weightKg} kg',
      if ((catchEntry.baitType ?? '').trim().isNotEmpty)
        'przynęta: ${catchEntry.baitType}',
      if ((catchEntry.baitColor ?? '').trim().isNotEmpty)
        'kolor: ${catchEntry.baitColor}',
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF7AA4FF).withValues(alpha: 0.14),
            const Color(0xFF6B95FF).withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: const Color(0xFF131C2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Row(
        children: [
          if (hasPhoto)
            GestureDetector(
              onTap: () => _openPhotoViewer(context, url),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  children: [
                    Image(
                      image: appThumbnailProvider(url, maxWidth: 320),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Icon(
                          LucideIcons.expand,
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    ),
                  ],
                ),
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
                LucideIcons.image,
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
                      )
                    else
                      Text(
                        'Brak danych',
                        style: TextStyle(
                          color: chrome.mutedText,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  details.isEmpty ? 'Brak danych' : details.join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: details.isEmpty
                        ? chrome.mutedText
                        : Colors.white.withValues(alpha: 0.70),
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

class _SpeciesWrap extends StatelessWidget {
  final Map<String, int> speciesCounts;

  const _SpeciesWrap({required this.speciesCounts});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final entries = speciesCounts.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gatunki w połowie',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Text(
            'Brak danych',
            style: TextStyle(
              color: chrome.mutedText,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in entries)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7AA4FF).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF7AA4FF).withValues(alpha: 0.36),
                    ),
                  ),
                  child: Text(
                    '${e.key} (${e.value})',
                    style: const TextStyle(
                      color: Color(0xFFDCE8FF),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _PhotoActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PhotoActionPill({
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
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.30),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openPhotoViewer(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  await showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: const Color(0xFF0B1121),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.image,
                      size: 16,
                      color: Color(0xFF7AA4FF),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Zdjęcie połowu',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (uri != null)
                      IconButton(
                        tooltip: 'Pobierz',
                        onPressed: () async {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        },
                        icon: const Icon(
                          LucideIcons.download,
                          color: Color(0xFF7AA4FF),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(LucideIcons.x, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image(
                      image: appImageProvider(url),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: Text(
                  'Przybliżaj gestem i przeciągaj zdjęcie.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.70),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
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
