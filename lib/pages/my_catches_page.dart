import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/app_state.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';
import 'session_summary_page.dart';

class MyCatchesPage extends StatelessWidget {
  const MyCatchesPage({super.key});

  List<CaughtFish> _recentPhotos(AppState state, {int limit = 12}) {
    final list = state.catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(limit).toList(growable: false);
  }

  String _spotNameForCatch(AppState state, CaughtFish c) {
    for (final s in state.sessions) {
      if (s.id == c.sessionId) return s.spot.name;
    }
    return 'Miejscówka';
  }

  void _openCatchPhoto(
    BuildContext context,
    CaughtFish catchEntry,
    String spotName,
  ) {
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
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Image(
                      image: appImageProvider(catchEntry.photoUrl ?? ''),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.surface2,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.image_not_supported,
                          color: Colors.white38,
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
                      catchEntry.fish,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    _dateLabel(catchEntry.createdAt),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                spotName,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (catchEntry.lengthCm != null)
                    _StatPill(
                      label: 'Długość',
                      value: '${catchEntry.lengthCm} cm',
                    ),
                  if (catchEntry.weightKg != null)
                    _StatPill(
                      label: 'Waga',
                      value:
                          '${catchEntry.weightKg!.toStringAsFixed(1)} kg',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final spotNames = {
      for (final s in state.sessions) s.id: s.spot.name,
    };
    final sessions = state.sessions;
    final recent = _recentPhotos(state);

    return Scaffold(
      appBar: AppBar(title: const Text('Moje wpisy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children:
            <Widget>[
                  if (recent.isNotEmpty) ...[
                    AppGradientCard(
                      backgroundColor: AppColors.accentBlue,
                      borderColor: null,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ostatnie zdjęcia',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 92,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: recent.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final c = recent[i];
                                final url = c.photoUrl!.trim();
                                return GestureDetector(
                                  onTap: () => _openCatchPhoto(
                                    context,
                                    c,
                                    spotNames[c.sessionId] ??
                                        _spotNameForCatch(state, c),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: AspectRatio(
                                      aspectRatio: 1,
                                      child: Image(
                                        image: appThumbnailProvider(
                                          url,
                                          maxWidth: 320,
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AppGradientCard(
                    backgroundColor: AppColors.accentBlue,
                    borderColor: null,
                    child: Row(
                      children: [
                        Expanded(
                          child: _Metric(
                            label: 'Dni',
                            value: '${sessions.length}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Metric(
                            label: 'Złowione ryby',
                            value: '${state.catches.length}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (sessions.isEmpty)
                    const AppGradientCard(
                      backgroundColor: AppColors.accentBlue,
                      borderColor: null,
                      child: Text(
                        'Brak zapisanych wpisów.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  else
                    ...sessions.map((s) {
                      final catches = state.catches
                          .where((c) => c.sessionId == s.id)
                          .toList(growable: false);
                      final photos = catches
                          .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
                          .toList(growable: false);
                      photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

                      final fishCounts = <String, int>{};
                      for (final c in catches) {
                        fishCounts.update(
                          c.fish,
                          (v) => v + 1,
                          ifAbsent: () => 1,
                        );
                      }
                      final species = fishCounts.keys.toList()..sort();
                      final methods =
                          catches.map((c) => c.method).toSet().toList()..sort();
                      final subtitleParts = <String>[
                        if (methods.isNotEmpty)
                          'metody: ${methods.join(', ')}'
                        else
                          'metody: —',
                        '${catches.length}× ryby',
                        if (species.isNotEmpty)
                          'gatunki: ${species.take(3).join(', ')}',
                      ];

                      return AppGradientCard(
                        onTap: () {
                          final result = EndSessionResult(
                            session: s,
                            catches: catches,
                            xpGained: (s.xpAtEnd == null)
                                ? 0
                                : ((s.xpAtEnd! - s.xpAtStart).clamp(
                                    0,
                                    1 << 30,
                                  )),
                            rewardPrompt: null,
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SessionSummaryPage(result: result),
                            ),
                          );
                        },
                        backgroundColor: AppColors.accentBlue,
                        borderColor: null,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Wpis dnia',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.spot.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              subtitleParts.join(' • '),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (photos.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 92,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: photos.length.clamp(0, 18),
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, i) {
                                    final c = photos[i];
                                    final url = c.photoUrl!.trim();
                                    return GestureDetector(
                                      onTap: () => _openCatchPhoto(
                                        context,
                                        c,
                                        spotNames[c.sessionId] ??
                                            _spotNameForCatch(state, c),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: AspectRatio(
                                          aspectRatio: 1,
                                          child: Image(
                                            image: appThumbnailProvider(
                                              url,
                                              maxWidth: 320,
                                            ),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                ]
                .animate(interval: 70.ms)
                .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }

  String _dateLabel(DateTime dt) {
    final d = DateTime(dt.year, dt.month, dt.day);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')} $hh:$mm';
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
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
