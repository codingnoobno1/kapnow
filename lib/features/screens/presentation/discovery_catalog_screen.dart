import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/routing/kapson_screen_args.dart';
import '../../../data/store_api.dart';
import '../../../domain/catalog_filters.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../product/presentation/product_page.dart';

class DiscoveryCatalogScreen extends StatelessWidget {
  const DiscoveryCatalogScreen({
    super.key,
    required this.title,
    this.kicker,
    required this.items,
    this.emptyMessage = 'No published styles match this edit yet.',
  });

  final String title;
  final String? kicker;
  final List<ShopItem> items;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: items.isEmpty
            ? Center(child: EmptyState(icon: Icons.checkroom_outlined, title: title, body: emptyMessage))
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: SectionHeader(kicker: kicker ?? 'Kapson.com catalog', title: '$title · ${items.length} styles'),
                    ),
                  ),
                  ProductGridSliver(
                    items: items,
                    keyPrefix: 'edit',
                    showHouseLabel: true,
                    onItemTap: (item) => openProduct(context, item, heroTag: 'edit-${item.id}'),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
      ),
    );
  }

  static Widget fromShelf(
    BuildContext context, {
    required String title,
    String? kicker,
    required List<ShopItem> Function(List<ShopItem> items) pick,
  }) {
    final shelf = context.watch<CatalogBloc>().state;
    return DiscoveryCatalogScreen(title: title, kicker: kicker, items: pick(shelf.items));
  }
}

List<ShopItem> discounted(List<ShopItem> items) => items.where((item) => item.mrp > item.price).toList();

List<ShopItem> featured(List<ShopItem> items) => items.take(24).toList();

Widget brandStorefrontScreen(BuildContext context, KapsonScreenArgs args) {
  final slug = args.brandSlug ?? '';
  final name = args.brandName ?? 'House';
  final shelf = context.watch<CatalogBloc>().state;
  HouseBrand? brand;
  for (final candidate in shelf.brands) {
    if (candidate.slug == slug) {
      brand = candidate;
      break;
    }
  }
  final items = itemsByOwnership(shelf.items, brand?.ownership ?? 'ThirdParty', brandSlug: slug);
  return DiscoveryCatalogScreen(title: name, kicker: 'Brand house', items: items, emptyMessage: 'No styles for $name yet.');
}