import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../models/spot.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';

class MyCatchesPage extends StatelessWidget {
  const MyCatchesPage({super.key});

  List<CaughtFish> _recentPhotos(AppState state, {int limit = 12}) {
    final list = state.catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(limit).toList(growable: false);
  }

  List<_TripGroup> _buildTrips(AppState state) {
    final catchesBySession = <String, List<CaughtFish>>{};
    for (final c in state.catches) {
      catchesBySession.putIfAbsent(c.sessionId, () => <CaughtFish>[]).add(c);
    }

    final sessions = state.sessions
        .where((s) => (catchesBySession[s.id]?.isNotEmpty ?? false))
        .toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    const mergeGap = Duration(hours: 12);
    final groups = <_TripGroup>[];

    for (final s in sessions) {
      final sessionCatches =
          List<CaughtFish>.from(catchesBySession[s.id] ?? const <CaughtFish>[])
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final sessionStart = sessionCatches.isNotEmpty ? sessionCatches.first.createdAt : s.startedAt;
      final sessionEnd = sessionCatches.isNotEmpty
          ? sessionCatches.last.createdAt
          : (s.endedAt ?? s.startedAt);

      final last = groups.isEmpty ? null : groups.last;
      final sameSpot = last != null && last.spot.id == s.spot.id;
      final gap = last == null ? null : sessionStart.difference(last.endedAt);
      final canMerge = sameSpot && gap != null && gap <= mergeGap;

      if (canMerge) {
        last.sessions.add(s);
        last.catches.addAll(sessionCatches);
        last.startedAt = sessionStart.isBefore(last.startedAt) ? sessionStart : last.startedAt;
        last.endedAt = sessionEnd.isAfter(last.endedAt) ? sessionEnd : last.endedAt;
      } else {
        groups.add(
          _TripGroup(
            spot: s.spot,
            sessions: <FishingSession>[s],
            catches: <CaughtFish>[...sessionCatches],
            startedAt: sessionStart,
            endedAt: sessionEnd,
          ),
        );
      }
    }

    for (final g in groups) {
      g.catches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      g.sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    }

    return groups.reversed.toList(growable: false);
  }

  void _openCatchPhoto(
    BuildContext context,
    CaughtFish catchEntry,
    String spotName,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => _CatchPhotoDialog(
        catchEntry: catchEntry,
        fishName: catchEntry.fish,
        spotName: spotName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final sessionsById = {for (final s in state.sessions) s.id: s};
    final recent = _recentPhotos(state);
    final trips = _buildTrips(state);
    final uniqueSpecies = state.catches.map((c) => c.fish).toSet().length;

    return Scaffold(
      appBar: AppBar(title: const Text('Moje wpisy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (recent.isNotEmpty) ...[
            AppGradientCard(
              backgroundColor: AppColors.surface2,
              borderColor: AppColors.divider.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ostatnie zdjęcia',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 82,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recent.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final c = recent[i];
                        final session = sessionsById[c.sessionId];
                        final spotName = session?.spot.name ?? 'Miejscówka';
                        return GestureDetector(
                          onTap: () => _openCatchPhoto(context, c, spotName),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Image(
                                image: appThumbnailProvider(
                                  c.photoUrl!.trim(),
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
            backgroundColor: AppColors.surface2,
            borderColor: AppColors.divider.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: _Metric(label: 'Połowy', value: '${trips.length}')),
                const SizedBox(width: 8),
                Expanded(child: _Metric(label: 'Ryby', value: '${state.catches.length}')),
                const SizedBox(width: 8),
                Expanded(child: _Metric(label: 'Gatunki', value: '$uniqueSpecies')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (trips.isEmpty)
            AppGradientCard(
              backgroundColor: AppColors.surface2,
              borderColor: AppColors.divider.withValues(alpha: 0.35),
              child: const Text(
                'Brak zapisanych wpisów.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ...trips.map((trip) {
              final fishCounts = <String, int>{};
              var totalPieces = 0;
              for (final c in trip.catches) {
                fishCounts.update(c.fish, (v) => v + c.quantity, ifAbsent: () => c.quantity);
                totalPieces += c.quantity;
              }
              final fishList = fishCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final speciesPreview = fishList.take(3).map((e) => e.key).join(', ');
              final photos = trip.catches
                  .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
                  .take(12)
                  .toList(growable: false);

              return AppGradientCard(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _TripDetailPage(trip: trip),
                    ),
                  );
                },
                backgroundColor: AppColors.surface2,
                borderColor: AppColors.divider.withValues(alpha: 0.35),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            trip.spot.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _tripDateLabel(trip),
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
                      '${fishCounts.length} gat. • $totalPieces szt.'
                      '${speciesPreview.isEmpty ? '' : ' • $speciesPreview'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    if (photos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 76,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: photos.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final c = photos[i];
                            return GestureDetector(
                              onTap: () => _openCatchPhoto(context, c, trip.spot.name),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: Image(
                                    image: appThumbnailProvider(c.photoUrl!.trim(), maxWidth: 320),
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
            .animate(interval: 55.ms)
            .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class _TripGroup {
  final FishingSpot spot;
  final List<FishingSession> sessions;
  final List<CaughtFish> catches;
  DateTime startedAt;
  DateTime endedAt;

  _TripGroup({
    required this.spot,
    required this.sessions,
    required this.catches,
    required this.startedAt,
    required this.endedAt,
  });
}

class _TripDetailPage extends StatelessWidget {
  final _TripGroup trip;

  const _TripDetailPage({required this.trip});

  @override
  Widget build(BuildContext context) {
    final fishCounts = <String, int>{};
    for (final c in trip.catches) {
      fishCounts.update(c.fish, (v) => v + c.quantity, ifAbsent: () => c.quantity);
    }
    final sortedSpecies = fishCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final photos = trip.catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Szczegóły połowu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppGradientCard(
            backgroundColor: AppColors.surface2,
            borderColor: AppColors.divider.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.spot.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _tripDateRangeLabel(trip),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _Metric(label: 'Gatunki', value: '${fishCounts.length}')),
                    const SizedBox(width: 8),
                    Expanded(child: _Metric(label: 'Sztuki', value: '${trip.catches.fold<int>(0, (s, c) => s + c.quantity)}')),
                    const SizedBox(width: 8),
                    Expanded(child: _Metric(label: 'Zdjęcia', value: '${photos.length}')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (sortedSpecies.isNotEmpty)
            AppGradientCard(
              backgroundColor: AppColors.surface2,
              borderColor: AppColors.divider.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gatunki i sztuki',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in sortedSpecies)
                        _StatPill(label: e.key, value: '${e.value} szt.')
                    ],
                  ),
                ],
              ),
            ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Zdjęcia ryb',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, i) {
                final c = photos[i];
                return GestureDetector(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => _CatchPhotoDialog(
                      fishName: c.fish,
                      catchEntry: c,
                      spotName: trip.spot.name,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image(
                      image: appThumbnailProvider(c.photoUrl!, maxWidth: 320),
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _CatchPhotoDialog extends StatelessWidget {
  final String fishName;
  final CaughtFish catchEntry;
  final String spotName;

  const _CatchPhotoDialog({
    required this.fishName,
    required this.catchEntry,
    required this.spotName,
  });

  @override
  Widget build(BuildContext context) {
    final url = (catchEntry.photoUrl ?? '').trim();
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: AspectRatio(
                aspectRatio: 1,
                child: url.isEmpty
                    ? const Center(
                        child: Text(
                          'Brak zdjęcia',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Image(image: appImageProvider(url), fit: BoxFit.cover),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fishName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(icon: LucideIcons.mapPin, label: 'Miejscówka', value: spotName),
                        _InfoRow(icon: LucideIcons.calendarDays, label: 'Dzień', value: _dateLabel(catchEntry.createdAt)),
                        if ((catchEntry.baitType ?? '').trim().isNotEmpty)
                          _InfoRow(icon: LucideIcons.fish, label: 'Przynęta', value: catchEntry.baitType!.trim()),
                        if ((catchEntry.baitColor ?? '').trim().isNotEmpty)
                          _InfoRow(icon: LucideIcons.palette, label: 'Kolor', value: catchEntry.baitColor!.trim()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (catchEntry.lengthCm != null)
                        _StatPill(label: 'Długość', value: '${catchEntry.lengthCm} cm'),
                      if (catchEntry.weightKg != null)
                        _StatPill(label: 'Waga', value: '${catchEntry.weightKg!.toStringAsFixed(1)} kg'),
                      if ((catchEntry.baitType ?? '').trim().isNotEmpty)
                        _StatPill(
                          label: 'Na co',
                          value: (catchEntry.baitColor ?? '').trim().isNotEmpty
                              ? '${catchEntry.baitType!.trim()} • ${catchEntry.baitColor!.trim()}'
                              : catchEntry.baitType!.trim(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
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

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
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
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _tripDateLabel(_TripGroup trip) {
  final start = DateTime(trip.startedAt.year, trip.startedAt.month, trip.startedAt.day);
  final end = DateTime(trip.endedAt.year, trip.endedAt.month, trip.endedAt.day);
  if (start == end) {
    return _shortDate(start);
  }
  return '${_shortDate(start)}–${_shortDate(end)}';
}

String _tripDateRangeLabel(_TripGroup trip) {
  final sameDay =
      trip.startedAt.year == trip.endedAt.year &&
      trip.startedAt.month == trip.endedAt.month &&
      trip.startedAt.day == trip.endedAt.day;
  if (sameDay) {
    return '${_fullDate(trip.startedAt)} • ${_time(trip.startedAt)}-${_time(trip.endedAt)}';
  }
  return '${_fullDate(trip.startedAt)} ${_time(trip.startedAt)} → ${_fullDate(trip.endedAt)} ${_time(trip.endedAt)}';
}

String _shortDate(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  return '$d.$m';
}

String _fullDate(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final y = dt.year.toString();
  return '$d.$m.$y';
}

String _time(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String _dateLabel(DateTime dt) {
  return '${_fullDate(dt)} ${_time(dt)}';
}
