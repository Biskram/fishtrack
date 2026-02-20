import 'package:flutter/material.dart';

import '../models/feed_post.dart';
import '../utils/constants.dart';
import '../widgets/app_gradient_card.dart';

class FishPostInfoPage extends StatelessWidget {
  final FeedPost post;
  final VoidCallback? onOpenSpot;

  const FishPostInfoPage({
    super.key,
    required this.post,
    this.onOpenSpot,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final weight = post.weightKg;
    final length = post.lengthCm;
    final method = post.method;
    final bait = post.baitType;
    final color = post.baitColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Info o zdobyczy'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Hero(
            tag: 'post_${post.id}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(
                  post.imageUrl,
                  fit: BoxFit.cover,
                  width: size.width,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.surface2,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.photo,
                      color: Colors.white70,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  post.fish,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                post.timeLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.straighten_rounded,
                label: length == null ? 'Długość: —' : 'Długość: $length cm',
              ),
              _InfoChip(
                icon: Icons.scale_rounded,
                label: weight == null ? 'Waga: —' : 'Waga: ${weight.toStringAsFixed(1)} kg',
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppGradientCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Na co złapana',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                if (method == null && bait == null)
                  Text(
                    'Brak danych o przynęcie.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (method != null)
                        _InfoChip(
                          icon: Icons.route_rounded,
                          label: 'Metoda: $method',
                        ),
                      if (bait != null)
                        _InfoChip(
                          icon: Icons.adjust_rounded,
                          label: 'Przynęta: $bait',
                        ),
                      if (color != null)
                        _InfoChip(
                          icon: Icons.palette_rounded,
                          label: 'Kolor: $color',
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppGradientCard(
            child: Row(
              children: [
                const Icon(Icons.place_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    post.spotName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (onOpenSpot != null)
                  TextButton(
                    onPressed: onOpenSpot,
                    child: const Text('Pokaż'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final bg = Color.lerp(AppColors.accentBlue, AppColors.background, 0.72)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.9)),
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
    );
  }
}
