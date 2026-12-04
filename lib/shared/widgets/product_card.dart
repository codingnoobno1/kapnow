import 'package:flutter/material.dart';

import '../../domain/models/shop_models.dart';
import '../../theme/kapson_theme.dart';
import 'kapson_ui.dart';
import 'product_image.dart';

/// Mobile product card: 3:4 photograph with hero, saving or new badge,
/// wishlist heart, brand kicker, serif name, and price with struck MRP.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.item,
    required this.onTap,
    this.showHouseLabel = false,
    this.imageKey,
    this.heroTag,
  });

  final ShopItem item;
  final VoidCallback onTap;
  final bool showHouseLabel;
  final Key? imageKey;

  /// Unique per placement so two rails on one page never share a hero.
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final image = ClipRRect(borderRadius: kapsonCardRadius, child: ColoredBox(color: palette.studio, child: ProductImage(item: item)));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: imageKey,
        onTap: onTap,
        borderRadius: kapsonCardRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (heroTag != null) Hero(tag: heroTag!, child: image) else image,
                  Positioned(left: 8, top: 8, child: _badge()),
                  Positioned(right: 6, top: 6, child: WishlistHeart(itemId: item.id, size: 32)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    showHouseLabel && item.isHouseLabel ? 'HOUSE OF KAPSON' : item.brand.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(fontSize: 10, color: item.isHouseLabel ? palette.gold : palette.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(fontFamily: 'Georgia', color: palette.ink, height: 1.25, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  PriceTag(item: item, compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge() {
    if (item.discountPercent >= 10) return KapsonBadge(label: '-${item.discountPercent}%', gold: true);
    if (item.isNew) return const KapsonBadge(label: 'NEW');
    if (item.badge.isNotEmpty) return KapsonBadge(label: item.badge.toUpperCase(), light: true);
    return const SizedBox.shrink();
  }
}

/// Height of the text block under a card's photograph, scaled with the system font size.
double productCardTextExtent(BuildContext context) => 92 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);

/// Kept for screens that size cards by ratio.
double productCardAspectRatio(BuildContext context) => 0.62 / MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);

SliverGridDelegate productGridDelegate(BuildContext context, {double horizontalPadding = 32}) {
  final width = MediaQuery.sizeOf(context).width;
  final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
  const spacing = 12.0;
  final cardWidth = (width - horizontalPadding - spacing * (columns - 1)) / columns;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: spacing,
    mainAxisSpacing: 18,
    mainAxisExtent: cardWidth * 4 / 3 + productCardTextExtent(context),
  );
}

class ProductGridSliver extends StatelessWidget {
  const ProductGridSliver({
    super.key,
    required this.items,
    required this.onItemTap,
    this.showHouseLabel = false,
    this.keyPrefix = 'grid',
  });

  final List<ShopItem> items;
  final void Function(ShopItem item) onItemTap;
  final bool showHouseLabel;

  /// Used for both the tap key and the hero tag: `$keyPrefix-$id`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      sliver: SliverGrid(
        gridDelegate: productGridDelegate(context),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = items[index];
            return ProductCard(
              item: item,
              showHouseLabel: showHouseLabel,
              imageKey: Key('$keyPrefix-${item.id}'),
              heroTag: '$keyPrefix-${item.id}',
              onTap: () => onItemTap(item),
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }
}

/// Horizontal rail of product cards.
class ProductRail extends StatelessWidget {
  const ProductRail({super.key, required this.items, required this.onItemTap, required this.keyPrefix, this.cardWidth = 156});

  final List<ShopItem> items;
  final void Function(ShopItem item, String heroTag) onItemTap;
  final String keyPrefix;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: cardWidth * 4 / 3 + productCardTextExtent(context) + 8,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          final tag = '$keyPrefix-${item.id}';
          return SizedBox(
            width: cardWidth,
            child: ProductCard(item: item, imageKey: Key(tag), heroTag: tag, onTap: () => onItemTap(item, tag)),
          );
        },
      ),
    );
  }
}
