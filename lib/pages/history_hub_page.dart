import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/app_gradient_button.dart';
import 'fishdex_page.dart';
import 'my_catches_page.dart';
import 'session_summary_page.dart';

class HistoryHubPage extends StatefulWidget {
  const HistoryHubPage({super.key});

  @override
  State<HistoryHubPage> createState() => _HistoryHubPageState();
}

class _HistoryHubPageState extends State<HistoryHubPage> {
  int? _tab; // null = wybór, 0 = Moje wpisy, 1 = FishDex

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF061A3A).withValues(alpha: 0.35),
            AppColors.background,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Text(
                    'Historia',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  if (_tab != null)
                    IconButton(
                      tooltip: 'Zmień widok',
                      icon: const Icon(Icons.grid_view_rounded),
                      onPressed: () => setState(() => _tab = null),
                    ),
                ],
              ),
            ),
            if (_tab == null) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  children: [
                    _HistoryChoiceButton(
                      label: 'Moje wpisy',
                      subtitle: 'Sesje, zdjęcia i statystyki',
                      icon: Icons.anchor_rounded,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    const SizedBox(height: 12),
                    _HistoryChoiceButton(
                      label: 'FishDex',
                      subtitle: 'Gatunki, rekordy i postęp',
                      icon: Icons.menu_book_rounded,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _HistoryToggleButton(
                        label: 'Moje wpisy',
                        selected: _tab == 0,
                        onTap: () => setState(() => _tab = 0),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HistoryToggleButton(
                        label: 'FishDex',
                        selected: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                    ),
                  ],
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
        colors: [AppColors.accentBlue, AppColors.primary],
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
            child: Icon(icon, color: Colors.white),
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
            Icons.chevron_right,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ],
      ),
    );
  }
}

class _HistoryToggleButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HistoryToggleButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppGradientButton(
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12),
      gradient: selected
          ? const LinearGradient(
              colors: [AppColors.accentBlue, AppColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : LinearGradient(
              colors: [
                AppColors.surface2,
                AppColors.surface2.withValues(alpha: 0.9),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: selected ? 1 : 0.82),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MyCatchesOverview extends StatelessWidget {
  const _MyCatchesOverview();

  List<CaughtFish> _recentPhotos(AppState state, {int limit = 10}) {
    final list = state.catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(limit).toList(growable: false);
  }

  int _countCatchesInLastDays(AppState state, int days) {
    final from = DateTime.now().subtract(Duration(days: days));
    return state.catches.where((c) => c.createdAt.isAfter(from)).fold<int>(
      0,
      (sum, c) => sum + c.quantity,
    );
  }

  int _countSessionsInLastDays(AppState state, int days) {
    final from = DateTime.now().subtract(Duration(days: days));
    return state.sessions.where((s) => s.startedAt.isAfter(from)).length;
  }

  void _openPhoto(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 1,
            child: Image(image: appImageProvider(url), fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final sessions = state.sessions;
    final recent = _recentPhotos(state, limit: 8);

    final sessionsWeek = _countSessionsInLastDays(state, 7);
    final sessionsPrevWeek = _countSessionsInLastDays(state, 14) - sessionsWeek;
    final fishWeek = _countCatchesInLastDays(state, 7);
    final fishPrevWeek = _countCatchesInLastDays(state, 14) - fishWeek;

    final deltaSessions = (sessionsWeek - sessionsPrevWeek);
    final deltaFish = (fishWeek - fishPrevWeek);

    final catchesBySession = <String, List<CaughtFish>>{};
    for (final c in state.catches) {
      catchesBySession.putIfAbsent(c.sessionId, () => []).add(c);
    }

    final sessionsSorted = List<FishingSession>.from(sessions)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Wszystkie sesje',
                value: '${sessions.length}',
                delta: deltaSessions == 0
                    ? '0 w tym tyg.'
                    : '${deltaSessions > 0 ? '+' : ''}$deltaSessions w tym tyg.',
                icon: Icons.anchor_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: 'Złowione ryby',
                value: '${state.catches.length}',
                delta: deltaFish == 0
                    ? '0 w tym tyg.'
                    : '${deltaFish > 0 ? '+' : ''}$deltaFish w tym tyg.',
                icon: Icons.catching_pokemon_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'Ostatnie zdjęcia',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (state.catches.isNotEmpty)
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const MyCatchesPage()),
                ),
                child: Text(
                  'Zobacz wszystkie',
                  style: TextStyle(
                    color: AppColors.primary.withValues(alpha: 0.95),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (recent.isEmpty)
          const AppGradientCard(
            child: Text(
              'Brak zdjęć w historii.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recent.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final c = recent[i];
                final url = c.photoUrl!.trim();
                return GestureDetector(
                  onTap: () => _openPhoto(context, url),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Image(
                        image: appThumbnailProvider(url, maxWidth: 320),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 16),
        Text(
          'Historia wypraw',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        if (sessionsSorted.isEmpty)
          const AppGradientCard(
            child: Text(
              'Brak zapisanych wpisów.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          for (final s in sessionsSorted.take(30)) ...[
            _SessionTile(
              session: s,
              catches: catchesBySession[s.id] ?? const [],
              onOpen: () {
                final catches = catchesBySession[s.id] ?? const [];
                final result = EndSessionResult(
                  session: s,
                  catches: catches,
                  xpGained: (s.xpAtEnd == null)
                      ? 0
                      : ((s.xpAtEnd! - s.xpAtStart).clamp(0, 1 << 30)),
                  rewardPrompt: null,
                );
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SessionSummaryPage(result: result),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String delta;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.delta,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AppGradientCard(
      padding: const EdgeInsets.all(14),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            child: Icon(
              icon,
              size: 48,
              color: AppColors.primary.withValues(alpha: 0.25),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                delta,
                style: TextStyle(
                  color: AppColors.primary.withValues(alpha: 0.95),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
    final method = session.method;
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

    String fmtDuration() {
      final end = session.endedAt ?? DateTime.now();
      final dur = end.difference(session.startedAt);
      final h = dur.inHours;
      final m = dur.inMinutes.remainder(60);
      if (h <= 0) return '$m min';
      return '${h}h ${m}m';
    }

    String? photo;
    for (final c in catches) {
      final u = (c.photoUrl ?? '').trim();
      if (u.isEmpty) continue;
      photo = u;
      break;
    }

    final primaryFish = () {
      final counts = <String, int>{};
      for (final c in catches) {
        counts.update(c.fish, (v) => v + c.quantity, ifAbsent: () => c.quantity);
      }
      final entries = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return entries.isEmpty ? null : entries.first.key;
    }();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: photo == null || photo.isEmpty
                    ? Container(
                        width: 68,
                        height: 68,
                        color: AppColors.surface,
                        child: Icon(
                          Icons.photo,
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
                    Text(
                      fmtDate(date),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.70),
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.spot.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _Pill(
                          label: method.isEmpty ? '—' : method,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${fmtDuration()}  •  $totalFish szt.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    if (primaryFish != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            'Gatunki',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            primaryFish,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color.withValues(alpha: 0.95),
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}
