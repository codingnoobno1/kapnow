import 'package:flutter/material.dart';

import '../../../core/media/editorial_assets.dart';
import '../../../theme/kapson_theme.dart';

class ShopHero extends StatelessWidget {
  const ShopHero({super.key, required this.onShopCatalog, required this.onSeeStores});

  final VoidCallback onShopCatalog;
  final VoidCallback onSeeStores;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final heroUrl = EditorialAssets.url(context, EditorialAssets.houseHero);
    final compact = MediaQuery.sizeOf(context).height < 720;
    return SizedBox(
      height: compact ? 200 : 240,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (heroUrl.startsWith('http'))
            Image.network(heroUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: palette.ink))
          else
            ColoredBox(color: palette.ink),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black.withValues(alpha: 0.78), Colors.black.withValues(alpha: 0.2)],
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('KAPSONS NOW · 30-minute delivery', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: palette.gold)),
                const SizedBox(height: 6),
                Text(
                  compact ? 'The kapson.com edit on your phone.' : 'The kapson.com edit, from the nearest hub.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontSize: compact ? 20 : 24),
                ),
                if (!compact) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Same houses, photographs, and prices. Hub pincodes unlock delivery until cutoff.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton(onPressed: onShopCatalog, child: const Text('Shop catalog')),
                    OutlinedButton(
                      onPressed: onSeeStores,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
                      child: const Text('See stores'),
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