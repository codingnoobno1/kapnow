import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../core/routing/kapson_nav.dart';
import '../../../core/routing/kapson_screen_args.dart';
import '../../../core/routing/kapson_screen_id.dart';
import '../../../data/store_api.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/delivery_promise.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shared/widgets/product_image.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../shop/bloc/product_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../local/phone_vault_cubit.dart';
import '../../shell/app_shell.dart';
import '../../shell/kapson_bottom_nav.dart';
import 'product_gallery_page.dart';

void openProduct(BuildContext context, ShopItem item, {String? heroTag}) =>
    Navigator.of(context).push(kapsonSlide(ProductPage(item: item, heroTag: heroTag)));

class ProductPage extends StatefulWidget {
  const ProductPage({super.key, required this.item, this.heroTag});

  final ShopItem item;
  final String? heroTag;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  late String _size = widget.item.sizes.isEmpty ? 'One size' : widget.item.sizes[widget.item.sizes.length > 1 ? 1 : 0];
  final _pages = PageController();
  int _photo = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PhoneVaultCubit>().recordView(widget.item.id);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _pickSize(ShopItem item) async {
    final picked = await showKapsonSheet<String>(context, (sheet) => _SizeSheet(item: item, selected: _size));
    if (picked != null && mounted) setState(() => _size = picked);
  }

  void _add(ShopItem item) {
    context.read<BagBloc>().add(BagItemAdded(item, _size));
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('${item.name} · $_size is in your bag'),
          action: SnackBarAction(label: 'View bag', onPressed: () => ShellScope.go(context, KapsonTab.bag, popToRoot: true)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProductBloc(
        context.read<StoreApi>(),
        widget.item,
        hubCode: context.read<PincodeBloc>().state.result?.hub?.code,
      )..add(const ProductOpened()),
      child: BlocBuilder<ProductBloc, ProductState>(
        builder: (context, product) {
          final item = product.item;
          final palette = context.kapson;
          final text = Theme.of(context).textTheme;
          final shelf = context.watch<CatalogBloc>().state.items;
          final fromBrand = shelf.where((other) => other.id != item.id && other.brandSlug.isNotEmpty && other.brandSlug == item.brandSlug).take(10).toList();
          final related = shelf
              .where((other) => other.id != item.id && (other.category == item.category || (item.gender.isNotEmpty && other.gender == item.gender)))
              .take(10)
              .toList();
          final width = MediaQuery.sizeOf(context).width;
          final photos = item.photos;
          final pageCount = photos.isEmpty ? 1 : photos.length;

          return PopScope(
            onPopInvokedWithResult: (_, __) => ScaffoldMessenger.of(context).removeCurrentSnackBar(),
            child: Scaffold(
              body: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    stretch: true,
                    expandedHeight: (width * 1.18).clamp(320.0, 620.0),
                    backgroundColor: palette.canvas,
                    leading: const _RoundBack(),
                    actions: [
                      Padding(padding: const EdgeInsets.only(right: 4), child: WishlistHeart(itemId: item.id, size: 40)),
                      Padding(padding: const EdgeInsets.only(right: 10), child: _BagButton()),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      stretchModes: const [StretchMode.zoomBackground],
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _pages,
                            itemCount: pageCount,
                            onPageChanged: (index) => setState(() => _photo = index),
                            itemBuilder: (context, index) {
                              final frame = GestureDetector(
                                onTap: () => Navigator.of(context).push(kapsonSlide(ProductGalleryPage(item: item, initialPage: index))),
                                child: ColoredBox(
                                  color: palette.studio,
                                  child: ProductImage(item: item, large: true, url: photos.isEmpty ? null : photos[index]),
                                ),
                              );
                              return index == 0 ? Hero(tag: widget.heroTag ?? 'pdp-${item.id}', child: frame) : frame;
                            },
                          ),
                          if (pageCount > 1)
                            Positioned(
                              bottom: 16,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (var i = 0; i < pageCount; i++)
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 220),
                                      margin: const EdgeInsets.symmetric(horizontal: 3),
                                      width: i == _photo ? 18 : 6,
                                      height: 6,
                                      decoration: BoxDecoration(color: i == _photo ? palette.ink : palette.ink.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(3)),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    sliver: SliverList.list(
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: InkWell(
                                key: const Key('product-brand'),
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => openKapsonScreen(
                                  context,
                                  KapsonScreenId.brandStorefront,
                                  args: KapsonScreenArgs(brandSlug: item.brandSlug, brandName: item.brand),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(child: Text(item.brand.toUpperCase(), overflow: TextOverflow.ellipsis, style: text.labelSmall?.copyWith(fontSize: 12))),
                                      Icon(Icons.chevron_right, size: 16, color: palette.gold),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (item.isNew) const Padding(padding: EdgeInsets.only(left: 6), child: KapsonBadge(label: 'NEW')),
                            if (item.badge.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 6), child: KapsonBadge(label: item.badge.toUpperCase(), gold: true)),
                            if (item.isHouseLabel) const Padding(padding: EdgeInsets.only(left: 6), child: KapsonBadge(label: 'HOUSE OF KAPSON', light: true)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(item.name, style: text.headlineMedium),
                        const SizedBox(height: 10),
                        PriceTag(item: item, large: true),
                        const SizedBox(height: 2),
                        Text(
                          product.busy ? 'Checking hub price…' : 'Inclusive of all taxes',
                          style: text.bodySmall?.copyWith(color: palette.muted),
                        ),
                        if (item.colourName.isNotEmpty || item.fit.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (item.colourName.isNotEmpty) _Fact(leading: _Dot(color: item.swatch), label: item.colourName),
                              if (item.fit.isNotEmpty) _Fact(leading: Icon(Icons.straighten, size: 14, color: palette.ink), label: item.fit),
                              _Fact(leading: Icon(Icons.category_outlined, size: 14, color: palette.ink), label: item.category),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),
                        const DeliveryPromiseCard(),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Text('Select size', style: text.titleMedium),
                            const Spacer(),
                            TextButton.icon(
                              key: const Key('size-guide'),
                              onPressed: () => openKapsonScreen(context, KapsonScreenId.sizeGuide),
                              icon: const Icon(Icons.straighten, size: 16),
                              label: const Text('Size guide'),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final size in item.sizes) _SizeBox(label: size, selected: _size == size, onTap: () => setState(() => _size = size)),
                            if (item.sizes.length > 3)
                              _SizeBox(key: const Key('size-sheet'), label: 'All', selected: false, onTap: () => _pickSize(item), icon: Icons.unfold_more),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text('Details', style: text.titleMedium),
                        const SizedBox(height: 8),
                        Text(item.note, style: text.bodyMedium),
                        const SizedBox(height: 14),
                        NavCard(
                          icon: Icons.local_laundry_service_outlined,
                          title: 'Fabric & care',
                          subtitle: item.care.isEmpty ? 'Composition and washing from the kapson.com listing' : item.care,
                          onTap: () => openKapsonScreen(context, KapsonScreenId.fabricCare, args: KapsonScreenArgs(item: item)),
                        ),
                        NavCard(
                          icon: Icons.inventory_2_outlined,
                          title: 'Hub price & stock',
                          subtitle: context.watch<PincodeBloc>().state.result?.hub?.name ?? 'Check a hub pincode for live stock',
                          onTap: () => openKapsonScreen(context, KapsonScreenId.hubPriceStock, args: KapsonScreenArgs(item: item)),
                        ),
                        NavCard(
                          icon: Icons.storefront_outlined,
                          title: 'Store availability',
                          subtitle: 'Try it on or collect it at a Kapson store',
                          onTap: () => openKapsonScreen(context, KapsonScreenId.storeAvailability, args: KapsonScreenArgs(item: item)),
                        ),
                        const SizedBox(height: 8),
                        const _TrustRow(),
                      ],
                    ),
                  ),
                  if (fromBrand.isNotEmpty) ...[
                    _RailHeader(
                      title: 'More from ${item.brand}',
                      onAll: () => openKapsonScreen(context, KapsonScreenId.brandStorefront, args: KapsonScreenArgs(brandSlug: item.brandSlug, brandName: item.brand)),
                    ),
                    SliverToBoxAdapter(child: ProductRail(items: fromBrand, keyPrefix: 'brand', onItemTap: (other, tag) => openProduct(context, other, heroTag: tag))),
                  ],
                  if (related.isNotEmpty) ...[
                    const _RailHeader(title: 'You may also like'),
                    SliverToBoxAdapter(child: ProductRail(items: related, keyPrefix: 'related', onItemTap: (other, tag) => openProduct(context, other, heroTag: tag))),
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
              bottomNavigationBar: StickyActionBar(
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatRupee(item.price), style: text.titleLarge?.copyWith(fontFamily: null, fontWeight: FontWeight.w700)),
                        Text('Size $_size', style: text.bodySmall?.copyWith(color: palette.muted)),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('add-to-bag'),
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: () => _add(item),
                        icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                        label: Text('Add $_size to bag'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RoundBack extends StatelessWidget {
  const _RoundBack();

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Material(
        color: palette.canvas.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: BackButton(color: palette.ink),
      ),
    );
  }
}

class _BagButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final count = context.select<BagBloc, int>((bag) => bag.state.count);
    return SizedBox.square(
      dimension: 40,
      child: Material(
        color: palette.canvas.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: 'Bag',
          onPressed: () => ShellScope.go(context, KapsonTab.bag, popToRoot: true),
          icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: Icon(Icons.shopping_bag_outlined, size: 20, color: palette.ink)),
        ),
      ),
    );
  }
}

class _SizeBox extends StatelessWidget {
  const _SizeBox({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Material(
      color: selected ? palette.ink : palette.canvas,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: selected ? palette.ink : palette.line)),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 54, minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: icon == null
              ? Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? palette.onInk : palette.ink))
              : Icon(icon, size: 18, color: palette.ink),
        ),
      ),
    );
  }
}

class _SizeSheet extends StatelessWidget {
  const _SizeSheet({required this.item, required this.selected});

  final ShopItem item;
  final String selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetHeader(title: 'Choose your size'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('The hub picks the exact size you choose.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.muted)),
        ),
        for (final size in item.sizes)
          ListTile(
            key: Key('size-option-$size'),
            title: Text(size, style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: size == selected ? Icon(Icons.check_circle, color: palette.ink) : Icon(Icons.radio_button_unchecked, color: palette.line),
            onTap: () => Navigator.of(context).pop(size),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.leading, required this.label});

  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: palette.studio, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [leading, const SizedBox(width: 6), Text(label, style: TextStyle(fontSize: 12.5, color: palette.ink))]),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: context.kapson.line)),
      );
}

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    Widget cell(IconData icon, String label) => Expanded(
          child: Column(
            children: [
              Icon(icon, color: palette.gold),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.inkSoft)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(color: palette.stone, borderRadius: kapsonCardRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cell(Icons.verified_outlined, 'Authorized\nbrands'),
          cell(Icons.bolt, '30-minute\nhub delivery'),
          cell(Icons.storefront_outlined, 'Collect at\nany store'),
        ],
      ),
    );
  }
}

class _RailHeader extends StatelessWidget {
  const _RailHeader({required this.title, this.onAll});

  final String title;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 24, 8, 4),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
              if (onAll != null) TextButton(onPressed: onAll, child: const Text('View all')),
            ],
          ),
        ),
      );
}
