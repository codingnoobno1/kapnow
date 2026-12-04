import 'package:flutter/material.dart';

import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/product_card.dart';

/// First-screen styles so shoppers see live catalog names without a long scroll.
class FeaturedRail extends StatelessWidget {
  const FeaturedRail({super.key, required this.items, required this.onItemTap});

  final List<ShopItem> items;
  final void Function(ShopItem item, String heroTag) onItemTap;

  @override
  Widget build(BuildContext context) => ProductRail(items: items.take(8).toList(), keyPrefix: 'item', onItemTap: onItemTap);
}
