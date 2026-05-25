import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_state.dart';
import '../ui/app_theme.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';

class FishDexDetailPage extends StatelessWidget {
  final String fishName;

  const FishDexDetailPage({super.key, required this.fishName});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final state = AppStateScope.of(context);

    final spotNames = <String, String>{};
    for (final s in state.sessions) {
      spotNames[s.spot.id] = s.spot.name;
    }

    final catches = state.catches
        .where((c) => c.fish == fishName)
        .toList(growable: false);
    catches.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (catches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(fishName)),
        body: Center(
          child: Text(
            'Brak wpisów dla tego gatunku.',
            style: TextStyle(color: chrome.mutedText),
          ),
        ),
      );
    }

    final stats = state.fishDexStats[fishName];

    CaughtFish? recordByLength;
    for (final c in catches) {
      final len = c.lengthCm;
      if (len == null) continue;
      final current = recordByLength;
      if (current == null || (current.lengthCm ?? 0) < len) recordByLength = c;
    }

    CaughtFish? recordByWeight;
    for (final c in catches) {
      final w = c.weightKg;
      if (w == null) continue;
      final current = recordByWeight;
      if (current == null || (current.weightKg ?? 0) < w) recordByWeight = c;
    }

    final record =
        recordByWeight ?? recordByLength ?? (catches.isNotEmpty ? catches.first : null);

    final recordUrl = (record?.photoUrl ?? '').trim();
    final latin = _latinNames[fishName];

    return Scaffold(
      backgroundColor: chrome.pageBackground,
      appBar: AppBar(title: Text(fishName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fishName,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          if (latin != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              latin,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: chrome.cardBackgroundAlt,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: chrome.cardBorder),
                      ),
                      child: Text(
                        '${stats?.count ?? catches.length} wpisów',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: recordUrl.isEmpty
                        ? Container(
                            color: chrome.cardBackgroundAlt,
                            child: Center(
                              child: Image.asset(
                                'odblokowana.png',
                                width: 120,
                                height: 120,
                                fit: BoxFit.contain,
                              ),
                            ),
                          )
                        : GestureDetector(
                            onTap: () => _openFishDexPhotoViewer(
                              context,
                              url: recordUrl,
                              title: fishName,
                            ),
                            child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image(
                                image: appImageProvider(recordUrl),
                                fit: BoxFit.cover,
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.18),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 10,
                                top: 10,
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.34),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.14),
                                    ),
                                  ),
                                  child: const Icon(
                                    LucideIcons.expand,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          )),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatBox(
                        icon: LucideIcons.fish,
                        label: 'Złowione',
                        value: '${stats?.count ?? catches.length}×',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatBox(
                        icon: LucideIcons.ruler,
                        label: 'Długość',
                        value: stats?.bestLengthCm == null ? '—' : '${stats!.bestLengthCm} cm',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _StatBox(
                  icon: LucideIcons.scale,
                  label: 'Waga',
                  value: stats?.bestWeightKg == null
                      ? '—'
                      : '${stats!.bestWeightKg!.toStringAsFixed(1)} kg',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Twoje zdjęcia',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 10),
          _PhotoGrid(
            fishName: fishName,
            catches: catches,
            spotNames: spotNames,
          ),
        ]
            .animate(interval: 60.ms)
            .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatBox({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: chrome.primaryAccentStrong),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: chrome.mutedText,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 20,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  final String fishName;
  final List<CaughtFish> catches;
  final Map<String, String> spotNames;

  const _PhotoGrid({
    required this.fishName,
    required this.catches,
    required this.spotNames,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final photos = catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);
    if (photos.isEmpty) {
      return Text(
        'Brak zdjęć — dodaj rybę ze zdjęciem, żeby pojawiły się tutaj.',
        style: TextStyle(color: chrome.mutedText),
      );
    }

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: photos.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (context, i) {
        final c = photos[i];
        final spotName = spotNames[c.spotId] ?? 'Miejscówka';
        return GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => _CatchPhotoDialog(
              fishName: fishName,
              catchEntry: c,
              spotName: spotName,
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
    final chrome = context.chrome;
    final url = (catchEntry.photoUrl ?? '').trim();
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          color: chrome.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: chrome.cardBorder),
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
                    ? Center(
                        child: Text(
                          'Brak zdjęcia',
                          style: TextStyle(color: chrome.mutedText),
                        ),
                      )
                    : GestureDetector(
                        onTap: () => _openFishDexPhotoViewer(
                          context,
                          url: url,
                          title: fishName,
                        ),
                        child: InteractiveViewer(
                          minScale: 1,
                          maxScale: 5,
                          child: Image(
                            image: appImageProvider(url),
                            fit: BoxFit.cover,
                          ),
                        ),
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
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: chrome.cardBackgroundAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: chrome.cardBorder),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: LucideIcons.mapPin,
                          label: 'Miejscówka',
                          value: spotName,
                        ),
                        _InfoRow(
                          icon: LucideIcons.calendarDays,
                          label: 'Dzień',
                          value: _formatDateTime(catchEntry.createdAt),
                        ),
                        if ((catchEntry.baitType ?? '').trim().isNotEmpty)
                          _InfoRow(
                            icon: LucideIcons.fish,
                            label: 'Przynęta',
                            value: catchEntry.baitType!.trim(),
                          ),
                        if ((catchEntry.baitColor ?? '').trim().isNotEmpty)
                          _InfoRow(
                            icon: LucideIcons.palette,
                            label: 'Kolor',
                            value: catchEntry.baitColor!.trim(),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (catchEntry.lengthCm != null)
                        _Chip(label: 'Długość', value: '${catchEntry.lengthCm} cm'),
                      if (catchEntry.weightKg != null)
                        _Chip(
                          label: 'Waga',
                          value: '${catchEntry.weightKg!.toStringAsFixed(1)} kg',
                        ),
                      if ((catchEntry.baitType ?? '').trim().isNotEmpty)
                        _Chip(
                          label: 'Na co',
                          value: (catchEntry.baitColor ?? '').trim().isNotEmpty
                              ? '${catchEntry.baitType!.trim()} • ${catchEntry.baitColor!.trim()}'
                              : catchEntry.baitType!.trim(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (url.isNotEmpty)
                          TextButton.icon(
                            onPressed: () async {
                              final uri = Uri.tryParse(url);
                              if (uri == null) return;
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                            icon: const Icon(LucideIcons.download, size: 16),
                            label: const Text('Pobierz'),
                          ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Zamknij'),
                        ),
                      ],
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

class _Chip extends StatelessWidget {
  final String label;
  final String value;

  const _Chip({required this.label, required this.value});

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
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: chrome.mutedText,
          fontWeight: FontWeight.w700,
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
    final chrome = context.chrome;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: chrome.primaryAccentStrong),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(
                color: chrome.mutedText,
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

String _formatDate(DateTime dt) {
  return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year.toString().padLeft(4, '0')}';
}

String _formatDateTime(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${_formatDate(dt)} $hh:$mm';
}

Future<void> _openFishDexPhotoViewer(
  BuildContext context, {
  required String url,
  required String title,
}) async {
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
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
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

const _latinNames = <String, String>{
  'Szczupak': 'Esox lucius',
  'Okoń': 'Perca fluviatilis',
  'Sandacz': 'Sander lucioperca',
  'Karp': 'Cyprinus carpio',
  'Leszcz': 'Abramis brama',
  'Płoć': 'Rutilus rutilus',
  'Sum': 'Silurus glanis',
  'Lin': 'Tinca tinca',
  'Węgorz': 'Anguilla anguilla',
  'Karaś': 'Carassius carassius',
  'Boleń': 'Aspius aspius',
  'Kleń': 'Squalius cephalus',
  'Amur': 'Ctenopharyngodon idella',
  'Wzdręga': 'Scardinius erythrophthalmus',
  'Krąp': 'Blicca bjoerkna',
  'Jaź': 'Leuciscus idus',
  'Brzana': 'Barbus barbus',
  'Ukleja': 'Alburnus alburnus',
  'Jazgarz': 'Gymnocephalus cernua',
  'Miętus': 'Lota lota',
  'Pstrąg potokowy': 'Salmo trutta m. fario',
  'Pstrąg tęczowy': 'Oncorhynchus mykiss',
};
