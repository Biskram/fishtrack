import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../models/spot.dart';
import '../services/app_state.dart';
import '../services/app_shell_actions.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/app_gradient_button.dart';
import 'fishdex_page.dart';
import 'session_summary_page.dart';

class HistoryHubPage extends StatefulWidget {
  const HistoryHubPage({super.key});

  @override
  State<HistoryHubPage> createState() => _HistoryHubPageState();
}

class _HistoryHubPageState extends State<HistoryHubPage> {
  int? _tab; // null = wybór, 0 = Moje wpisy, 1 = FishDex

  bool _handleScroll(ScrollNotification notification) {
    if (_tab == null) return false;
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification ||
        notification is OverscrollNotification) {
      final offset = notification.metrics.pixels;
      // In historii: chowamy od razu po minimalnym scrollu w dół,
      // pokazujemy dopiero gdy użytkownik wróci na samą górę listy.
      AppShellActions.setShellTopBarVisible?.call(offset <= 0.5);
    }
    return false;
  }

  void _setTab(int? value) {
    setState(() {
      _tab = value;
    });
    AppShellActions.setShellTopBarVisible?.call(true);
  }

  @override
  void dispose() {
    AppShellActions.setShellTopBarVisible?.call(true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleScroll,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  const SizedBox(height: 8),
                  if (_tab == null) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        children: [
                          _HistoryChoiceButton(
                            label: 'Moje wpisy',
                            subtitle: 'Sesje, zdjęcia i statystyki',
                            icon: LucideIcons.anchor,
                            onTap: () => _setTab(0),
                          ),
                          const SizedBox(height: 12),
                          _HistoryChoiceButton(
                            label: 'FishDex',
                            subtitle: 'Gatunki, rekordy i postęp',
                            icon: LucideIcons.bookOpen,
                            onTap: () => _setTab(1),
                          ),
                        ],
                      )
                          .animate()
                          .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                          .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
                    ),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _HistoryToggleButton(
                                label: 'Moje wpisy',
                                icon: LucideIcons.scrollText,
                                selected: _tab == 0,
                                onTap: () => _setTab(0),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _HistoryToggleButton(
                                label: 'FishDex',
                                icon: LucideIcons.bookOpen,
                                selected: _tab == 1,
                                onTap: () => _setTab(1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeOutCubic,
                        child: _tab == 0
                            ? ListView(
                                key: const ValueKey('catches'),
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                children: const [_MyCatchesOverview()],
                              )
                            : const FishDexPage(key: ValueKey('dex')),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryChoiceButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _HistoryChoiceButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppGradientButton(
      onPressed: onTap,
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        colors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            LucideIcons.chevronRight,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ],
      ),
    );
  }
}

class _HistoryToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _HistoryToggleButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: selected
            ? const LinearGradient(
                colors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: selected ? null : Colors.white.withValues(alpha: 0.02),
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: const Color(0xFF749EFE).withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.78),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: selected ? 1 : 0.82),
                    fontWeight: FontWeight.w900,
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

class _MyCatchesOverview extends StatelessWidget {
  const _MyCatchesOverview();

  List<_OverviewTripGroup> _buildGroupedTrips(AppState state) {
    final catchesBySession = <String, List<CaughtFish>>{};
    for (final c in state.catches) {
      catchesBySession.putIfAbsent(c.sessionId, () => <CaughtFish>[]).add(c);
    }

    final sessions = state.sessions
        .where((s) => (catchesBySession[s.id]?.isNotEmpty ?? false))
        .toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    const mergeGap = Duration(hours: 12);
    final groups = <_OverviewTripGroup>[];

    for (final s in sessions) {
      final sessionCatches =
          List<CaughtFish>.from(catchesBySession[s.id] ?? const <CaughtFish>[])
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (sessionCatches.isEmpty) continue;

      final startAt = sessionCatches.first.createdAt;
      final endAt = sessionCatches.last.createdAt;

      final last = groups.isEmpty ? null : groups.last;
      final sameSpot = last != null && last.spot.id == s.spot.id;
      final gap = last == null ? null : startAt.difference(last.endedAt);
      final canMerge = sameSpot && gap != null && gap <= mergeGap;

      if (canMerge) {
        last.sessions.add(s);
        last.catches.addAll(sessionCatches);
        if (startAt.isBefore(last.startedAt)) last.startedAt = startAt;
        if (endAt.isAfter(last.endedAt)) last.endedAt = endAt;
      } else {
        groups.add(
          _OverviewTripGroup(
            spot: s.spot,
            sessions: <FishingSession>[s],
            catches: <CaughtFish>[...sessionCatches],
            startedAt: startAt,
            endedAt: endAt,
          ),
        );
      }
    }

    for (final g in groups) {
      g.sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      g.catches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return groups.reversed.toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final groupedTrips = _buildGroupedTrips(state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Historia wypraw',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        if (groupedTrips.isEmpty)
          const AppGradientCard(
            child: Text(
              'Brak zapisanych wpisów.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          for (final trip in groupedTrips.take(30)) ...[
            () {
              final latestSession = trip.sessions.first;
              final syntheticSession = trip.sessions.length == 1
                  ? latestSession
                  : FishingSession(
                      id: '${latestSession.id}::merged',
                      spot: latestSession.spot,
                      method: '',
                      startedAt: trip.startedAt,
                      endedAt: trip.endedAt,
                      shared: trip.sessions.any((s) => s.shared),
                      xpAtStart: latestSession.xpAtStart,
                      xpAtEnd: latestSession.xpAtEnd,
                    );
              final catches = List<CaughtFish>.from(trip.catches);
              return _SessionTile(
                session: syntheticSession,
                catches: catches,
                onOpen: () {
                  final result = EndSessionResult(
                    session: syntheticSession,
                    catches: catches,
                    xpGained: (syntheticSession.xpAtEnd == null)
                        ? 0
                        : ((syntheticSession.xpAtEnd! - syntheticSession.xpAtStart)
                            .clamp(0, 1 << 30)),
                    rewardPrompt: null,
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SessionSummaryPage(result: result),
                    ),
                  );
                },
              );
            }(),
            const SizedBox(height: 10),
          ],
      ],
    )
        .animate()
        .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.03, end: 0, curve: Curves.easeOutCubic);
  }
}

class _OverviewTripGroup {
  final FishingSpot spot;
  final List<FishingSession> sessions;
  final List<CaughtFish> catches;
  DateTime startedAt;
  DateTime endedAt;

  _OverviewTripGroup({
    required this.spot,
    required this.sessions,
    required this.catches,
    required this.startedAt,
    required this.endedAt,
  });
}

class _SessionTile extends StatelessWidget {
  final FishingSession session;
  final List<CaughtFish> catches;
  final VoidCallback onOpen;

  const _SessionTile({
    required this.session,
    required this.catches,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final date = session.startedAt;
    final totalFish = catches.fold<int>(0, (s, c) => s + c.quantity);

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

    String? photo;
    for (final c in catches) {
      final u = (c.photoUrl ?? '').trim();
      if (u.isEmpty) continue;
      photo = u;
      break;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF101726),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Row(
                children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: photo == null || photo.isEmpty
                    ? Container(
                        width: 68,
                        height: 68,
                        color: AppColors.surface,
                        child: Icon(
                          LucideIcons.image,
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      )
                    : Image(
                        image: appThumbnailProvider(photo, maxWidth: 320),
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: const Color(0xFF7AA4FF),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF7AA4FF).withValues(alpha: 0.45),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            session.spot.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _HistoryOutlineChip(label: '$totalFish szt.'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _HistoryOutlineChip(
                          label: fmtDate(date),
                          icon: LucideIcons.calendar,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF7AA4FF).withValues(alpha: 0.45),
                  ),
                  color: const Color(0xFF7AA4FF).withValues(alpha: 0.10),
                ),
                child: const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: Color(0xFF7AA4FF),
                ),
              ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryOutlineChip extends StatelessWidget {
  final String label;
  final IconData? icon;

  const _HistoryOutlineChip({
    required this.label,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF7AA4FF).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF7AA4FF).withValues(alpha: 0.42),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: const Color(0xFFBFD3FF)),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFDCE8FF),
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
