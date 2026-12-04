import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../core/routing/kapson_nav.dart';
import '../../../core/routing/kapson_screen_args.dart';
import '../../../core/routing/kapson_screen_id.dart';
import '../../../domain/catalog_filters.dart';
import '../../../shared/widgets/brand_strip.dart';
import '../../../shared/widgets/delivery_promise.dart';
import '../../../shared/widgets/department_tiles.dart';
import '../../../shared/widgets/load_failure.dart';
import '../../../shared/widgets/pin_card.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../catalog/presentation/catalog_page.dart';
import '../../local/phone_vault_cubit.dart';
import '../../product/presentation/product_page.dart';
import '../../shell/app_shell.dart';
import '../../shell/kapson_bottom_nav.dart';
import '../../stores/presentation/stores_page.dart';
import '../../tracking/presentation/tracking_page.dart';
import '../widgets/featured_rail.dart';
import '../widgets/shop_hero.dart';
import '../widgets/stores_preview_section.dart';

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  String? _partnerSlug;
  String? _houseSlug;

  void _openCatalog({String? brand, String? ownership, String? gender, String? category, String? title}) {
    Navigator.of(context).push(kapsonSlide(CatalogPage(initialBrand: brand, initialOwnership: ownership, initialGender: gender, initialCategory: category, title: title)));
  }

  void _openStores() => ShellScope.go(context, KapsonTab.stores, fallback: const StoresPage());

  @override
  Widget build(BuildContext context) {
    final bag = context.watch<BagBloc>().state;
    final palette = context.kapson;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('KAPSONS NOW'),
        actions: [
          if (bag.order != null)
            IconButton(
              key: const Key('open-tracking'),
              tooltip: 'Track order',
              onPressed: () => Navigator.of(context).push(kapsonSlide(TrackingPage(order: bag.order!))),
              icon: const Icon(Icons.local_shipping_outlined),
            ),
          IconButton(
            key: const Key('open-wishlist'),
            tooltip: 'Wishlist',
            onPressed: () => openKapsonScreen(context, KapsonScreenId.wishlist),
            icon: const Icon(Icons.favorite_border),
          ),
          IconButton(
            key: const Key('theme-toggle'),
            tooltip: 'Palette',
            onPressed: () => context.read<ThemeBloc>().add(const ThemeToggled()),
            icon: const Icon(Icons.contrast),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                const _LocationChip(),
                const SizedBox(height: 8),
                _SearchPill(onTap: () => ShellScope.go(context, KapsonTab.catalog, fallback: const CatalogPage())),
              ],
            ),
          ),
        ),
      ),
      body: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, shelf) {
          if (!shelf.ready) return const Center(child: CircularProgressIndicator());
          if (shelf.error != null && shelf.items.isEmpty) {
            return LoadFailure(message: shelf.error!, onRetry: () => context.read<CatalogBloc>().add(const CatalogRequested()));
          }
          final partners = partnerBrands(shelf.brands);
          final houses = houseBrands(shelf.brands);
          final partnerItems = itemsByOwnership(shelf.items, 'ThirdParty', brandSlug: _partnerSlug).take(8).toList();
          final houseItems = itemsByOwnership(shelf.items, 'OwnBrand', brandSlug: _houseSlug).take(8).toList();
          final offers = shelf.items.where((item) => item.discountPercent > 0).toList()..sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
          final recent = context.read<PhoneVaultCubit>().resolveItems(shelf.items, context.watch<PhoneVaultCubit>().state.recentSkus).take(8).toList();
          final pinChecked = context.watch<PincodeBloc>().state.result != null;

          return RefreshIndicator(
            color: palette.ink,
            onRefresh: () async {
              final catalog = context.read<CatalogBloc>()..add(const CatalogRequested());
              await catalog.stream.firstWhere((state) => state.ready);
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: ShopHero(onShopCatalog: () => _openCatalog(), onSeeStores: _openStores)),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                if (pinChecked)
                  const SliverToBoxAdapter(child: DeliveryPromiseCard(margin: EdgeInsets.fromLTRB(16, 0, 16, 8)))
                else
                  SliverToBoxAdapter(child: PinCard(styleCount: shelf.items.length, storeCount: shelf.stores.length)),
                SliverToBoxAdapter(
                  child: SectionHeader(kicker: 'On the floor now', title: 'Featured styles', actionLabel: 'See all', onAction: () => _openCatalog()),
                ),
                SliverToBoxAdapter(child: FeaturedRail(items: shelf.items, onItemTap: (item, tag) => openProduct(context, item, heroTag: tag))),
                if (offers.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      kicker: 'Under MRP',
                      title: 'Offers this week',
                      accentKicker: true,
                      actionLabel: 'All offers',
                      onAction: () => openKapsonScreen(context, KapsonScreenId.offersUnderMrp),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: ProductRail(items: offers.take(8).toList(), keyPrefix: 'offer', onItemTap: (item, tag) => openProduct(context, item, heroTag: tag)),
                  ),
                ],
                SliverToBoxAdapter(
                  child: BrandHouseStrip(
                    partners: partners,
                    houses: houses,
                    onPartnerTap: (b) => openKapsonScreen(context, KapsonScreenId.brandStorefront, args: KapsonScreenArgs(brandSlug: b.slug, brandName: b.name)),
                    onHouseTap: (b) => openKapsonScreen(context, KapsonScreenId.brandStorefront, args: KapsonScreenArgs(brandSlug: b.slug, brandName: b.name)),
                    onAllPartners: () => _openCatalog(ownership: 'ThirdParty', title: 'Partner houses'),
                    onAllHouses: () => _openCatalog(ownership: 'OwnBrand', title: 'House of Kapson'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(kicker: 'Departments', title: 'Curated by wardrobe', actionLabel: 'Browse', onAction: () => _openCatalog()),
                ),
                SliverToBoxAdapter(
                  child: DepartmentTiles(
                    onDepartment: ({gender, category}) => _openCatalog(gender: gender, category: category, title: gender ?? category),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    kicker: 'Global partner houses',
                    title: 'Authorized international boutiques',
                    actionLabel: 'All partners',
                    onAction: () => _openCatalog(ownership: 'ThirdParty', title: 'Partner houses'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: BrandTabRow(brands: partners, selectedSlug: _partnerSlug, onSelected: (slug) => setState(() => _partnerSlug = slug)),
                ),
                ProductGridSliver(items: partnerItems, keyPrefix: 'partner', onItemTap: (item) => openProduct(context, item, heroTag: 'partner-${item.id}')),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    kicker: 'House of Kapson',
                    title: 'Designed in-house',
                    accentKicker: true,
                    actionLabel: 'House labels',
                    onAction: () => _openCatalog(ownership: 'OwnBrand', title: 'House of Kapson'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: BrandTabRow(brands: houses, selectedSlug: _houseSlug, onSelected: (slug) => setState(() => _houseSlug = slug), allLabel: 'All labels'),
                ),
                ProductGridSliver(items: houseItems, keyPrefix: 'house', showHouseLabel: true, onItemTap: (item) => openProduct(context, item, heroTag: 'house-${item.id}')),
                if (recent.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      kicker: 'On this phone',
                      title: 'Recently viewed',
                      actionLabel: 'See all',
                      onAction: () => openKapsonScreen(context, KapsonScreenId.recentlyViewed),
                    ),
                  ),
                  SliverToBoxAdapter(child: ProductRail(items: recent, keyPrefix: 'recent', onItemTap: (item, tag) => openProduct(context, item, heroTag: tag))),
                ],
                SliverToBoxAdapter(child: StoresPreviewSection(stores: shelf.stores, onOpenStores: _openStores)),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        child: bag.count == 0
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: Material(
                  color: palette.ink,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: const Key('review-bag'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => ShellScope.go(context, KapsonTab.bag, popToRoot: true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Icon(Icons.shopping_bag, color: palette.gold, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${bag.count} in bag · ${formatRupee(bag.total)}',
                              style: TextStyle(color: palette.onInk, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text('Review bag', style: TextStyle(color: palette.onInk, fontWeight: FontWeight.w600)),
                          Icon(Icons.chevron_right, color: palette.onInk),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip();

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final pin = context.watch<PincodeBloc>().state.result;
    final now = pin?.offersNow == true;
    final label = pin == null ? 'Set delivery pincode' : (now ? '30 min · ${pin.pincode} · ${pin.hub?.name ?? ''}' : 'Click & Collect · ${pin.pincode}');
    return InkWell(
      key: const Key('location-chip'),
      borderRadius: BorderRadius.circular(8),
      onTap: () => showPincodeSheet(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(now ? Icons.bolt : Icons.location_on_outlined, size: 18, color: now ? palette.gold : palette.ink),
            const SizedBox(width: 6),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: palette.ink))),
            Icon(Icons.keyboard_arrow_down, size: 18, color: palette.ink),
          ],
        ),
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Material(
      color: palette.studio,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        key: const Key('search-pill'),
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(Icons.search, color: palette.muted),
              const SizedBox(width: 10),
              Expanded(child: Text('Search brands, styles, colours', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: palette.muted))),
            ],
          ),
        ),
      ),
    );
  }
}
