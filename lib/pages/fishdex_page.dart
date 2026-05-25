import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/app_state.dart';
import '../ui/app_theme.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';
import 'fishdex_detail_page.dart';

class FishDexPage extends StatefulWidget {
  const FishDexPage({super.key});

  @override
  State<FishDexPage> createState() => _FishDexPageState();
}

class _FishDexPageState extends State<FishDexPage>
    with TickerProviderStateMixin {
  OverlayEntry? _overlay;
  AnimationController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    _overlay?.remove();
    super.dispose();
  }

  void _showUndiscoveredToast(String fishName) {
    _overlay?.remove();
    _controller?.dispose();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 160),
    );
    final anim = CurvedAnimation(
      parent: _controller!,
      curve: Curves.easeOutCubic,
    );

    _overlay = OverlayEntry(
      builder: (context) {
        final w = MediaQuery.sizeOf(context).width;
        return Positioned(
          left: 16,
          right: 16,
          bottom: 86,
          child: FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.12),
                end: Offset.zero,
              ).animate(anim),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxWidth: w.clamp(240, 520)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        'nieodblokowana.png',
                        width: 22,
                        height: 22,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Złów $fishName, żeby odblokować!',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    Overlay.of(context).insert(_overlay!);
    _controller!.forward();
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      if (!mounted) return;
      await _controller?.reverse();
      _overlay?.remove();
      _overlay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final state = AppStateScope.of(context);
    final stats = state.fishDexStats;

    final discovered = _species.where((n) => (stats[n]?.count ?? 0) > 0).length;
    final total = _species.length;
    final progress = total == 0 ? 0.0 : (discovered / total).clamp(0.0, 1.0);

    String? latestPhotoFor(String fish) {
      CaughtFish? best;
      for (final c in state.catches) {
        if (c.fish != fish) continue;
        final u = (c.photoUrl ?? '').trim();
        if (u.isEmpty) continue;
        if (best == null || c.createdAt.isAfter(best.createdAt)) best = c;
      }
      return best?.photoUrl?.trim();
    }

    final items = _species
        .map((name) {
          final s = stats[name];
          final caught = (s?.count ?? 0) > 0;
          return _DexGridItem(
            name: name,
            caught: caught,
            count: s?.count ?? 0,
            bestLengthCm: s?.bestLengthCm,
            bestWeightKg: s?.bestWeightKg,
            photoUrl: latestPhotoFor(name),
          );
        })
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                      'Postęp kolekcji',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                  Text(
                    '$discovered / $total',
                    style: TextStyle(
                      color: chrome.mutedText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 7,
                  color: chrome.cardBackgroundAlt,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: chrome.primaryGradient,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(progress * 100).round()}% odkryte',
                style: TextStyle(
                  color: chrome.mutedText,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.78,
          ),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final it = items[i];
            return _FishDexGridTile(
              item: it,
              onTap: () {
                if (!it.caught) {
                  _showUndiscoveredToast(it.name);
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FishDexDetailPage(fishName: it.name),
                  ),
                );
              },
            );
          },
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.03, end: 0, curve: Curves.easeOutCubic);
  }
}

class _DexGridItem {
  final String name;
  final bool caught;
  final int count;
  final int? bestLengthCm;
  final double? bestWeightKg;
  final String? photoUrl;

  const _DexGridItem({
    required this.name,
    required this.caught,
    required this.count,
    required this.bestLengthCm,
    required this.bestWeightKg,
    required this.photoUrl,
  });
}

class _FishDexGridTile extends StatelessWidget {
  final _DexGridItem item;
  final VoidCallback onTap;

  const _FishDexGridTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final opacity = item.caught ? 1.0 : 0.40;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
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
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: item.photoUrl == null
                      ? Opacity(
                          opacity: opacity,
                          child: Center(
                            child: Image.asset(
                              item.caught ? 'odblokowana.png' : 'nieodblokowana.png',
                              width: 84,
                              height: 84,
                              fit: BoxFit.contain,
                            ),
                          ),
                        )
                      : Opacity(
                          opacity: opacity,
                          child: Image(
                            image: appThumbnailProvider(
                              item.photoUrl!,
                              maxWidth: 520,
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                  ),
                  child: Text(
                    '${item.count}×',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(
                          alpha: item.caught ? 0.28 : 0.18,
                        ),
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                      ),
                      child: Opacity(
                        opacity: opacity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.ruler,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  item.bestLengthCm == null
                                      ? '—'
                                      : '${item.bestLengthCm} cm',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Icon(
                                  LucideIcons.scale,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  item.bestWeightKg == null
                                      ? '—'
                                      : '${item.bestWeightKg} kg',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _species = <String>[
  'Okoń',
  'Szczupak',
  'Sandacz',
  'Karp',
  'Amur',
  'Płoć',
  'Wzdręga',
  'Leszcz',
  'Krąp',
  'Jaź',
  'Boleń',
  'Kleń',
  'Brzana',
  'Świnka',
  'Jelec',
  'Certa',
  'Sum',
  'Lin',
  'Karaś',
  'Karaś srebrzysty',
  'Węgorz',
  'Miętus',
  'Pstrąg potokowy',
  'Pstrąg tęczowy',
  'Troć wędrowna',
  'Łosoś',
  'Głowacica',
  'Sieja',
  'Sielawa',
  'Stynka',
  'Ukleja',
  'Kiełb',
  'Koza',
  'Różanka',
  'Ciernik',
  'Jazgarz',
  'Głowacz',
  'Tołpyga',
  'Peluga',
  'Jesiotr',
  'Pstrąg źródlany',
  'Szczupak amerykański',
];
