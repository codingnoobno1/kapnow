import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/delivery_promise.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shared/widgets/product_image.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/checkout_bloc.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../checkout/presentation/checkout_flow.dart';
import '../../local/phone_vault_cubit.dart';
import '../../product/presentation/product_page.dart';
import '../../shell/app_shell.dart';
import '../../shell/kapson_bottom_nav.dart';
import '../../tracking/presentation/tracking_page.dart';

class BagPage extends StatelessWidget {
  const BagPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bag = context.watch<BagBloc>().state;
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final pin = context.watch<PincodeBloc>().state.result;
    final mode = pin?.offersNow == true ? FulfillmentMode.kapsonsNow : FulfillmentMode.clickAndCollect;
    final mrpTotal = bag.lines.fold<int>(0, (sum, line) => sum + (line.item.mrp > line.item.price ? line.item.mrp : line.item.price) * line.qty);
    final savings = mrpTotal - bag.total;
    final shipping = estimatedShipping(mode, bag.total);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.of(context).canPop(),
        title: Text(bag.count == 0 ? 'Bag' : 'Bag · ${bag.count}'),
      ),
      body: bag.lines.isEmpty
          ? _EmptyBag(order: bag.order)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                const DeliveryPromiseCard(),
                const SizedBox(height: 16),
                for (final line in bag.lines) _LineCard(line: line),
                const SizedBox(height: 6),
                KapsonCard(
                  color: palette.stone,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order summary', style: text.titleMedium),
                      const SizedBox(height: 8),
                      AmountRow(label: 'Bag total (MRP)', value: formatRupee(mrpTotal)),
                      if (savings > 0) AmountRow(label: 'You save', value: '−${formatRupee(savings)}', accent: true),
                      AmountRow(label: mode == FulfillmentMode.kapsonsNow ? '30-minute delivery' : 'Click & Collect', value: shipping == 0 ? 'Free' : formatRupee(shipping)),
                      const Divider(height: 20),
                      AmountRow(label: 'Estimated total', value: formatRupee(bag.total + shipping), strong: true),
                      const SizedBox(height: 4),
                      Text('Delivery is free from ₹4,999. The store confirms the final fee.', style: text.bodySmall?.copyWith(color: palette.muted)),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: bag.lines.isEmpty
          ? null
          : StickyActionBar(
              child: Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatRupee(bag.total), style: text.titleLarge?.copyWith(fontFamily: null, fontWeight: FontWeight.w700)),
                      Text('${bag.count} pieces', style: text.bodySmall?.copyWith(color: palette.muted)),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FilledButton(
                      key: const Key('place-order'),
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: () => startCheckout(context),
                      child: Text('Checkout · ${formatRupee(bag.total)}'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({required this.line});

  final BagLine line;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bag = context.read<BagBloc>();
    return Dismissible(
      key: ValueKey('line-${line.item.id}-${line.size}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: const Color(0xFF9B2C2C), borderRadius: kapsonCardRadius),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.delete_outline, color: Colors.white), SizedBox(width: 6), Text('Remove', style: TextStyle(color: Colors.white))]),
      ),
      onDismissed: (_) {
        bag.add(BagQuantityChanged(line, -line.qty));
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('${line.item.name} removed'),
            action: SnackBarAction(label: 'Undo', onPressed: () {
              for (var i = 0; i < line.qty; i++) {
                bag.add(BagItemAdded(line.item, line.size));
              }
            }),
          ));
      },
      child: KapsonCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        onTap: () => openProduct(context, line.item),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 84, height: 112, child: ProductImage(item: line.item))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.item.brand.toUpperCase(), style: text.labelSmall?.copyWith(fontSize: 10)),
                  const SizedBox(height: 2),
                  Text(line.item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleMedium?.copyWith(fontFamily: 'Georgia', fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      _Tag('Size ${line.size}'),
                      if (line.item.colourName.isNotEmpty) _Tag(line.item.colourName),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: PriceTag(item: line.item)),
                      _Stepper(line: line),
                    ],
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

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: context.kapson.studio, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 12, color: context.kapson.ink)),
      );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.line});

  final BagLine line;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    Widget button(IconData icon, String tip, int delta) => InkResponse(
          onTap: () => context.read<BagBloc>().add(BagQuantityChanged(line, delta)),
          radius: 18,
          child: Tooltip(message: tip, child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 16, color: palette.ink))),
        );
    return Container(
      decoration: BoxDecoration(border: Border.all(color: palette.line), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(line.qty == 1 ? Icons.delete_outline : Icons.remove, 'Fewer', -1),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('${line.qty}', style: const TextStyle(fontWeight: FontWeight.w700))),
          button(Icons.add, 'More', 1),
        ],
      ),
    );
  }
}

class _EmptyBag extends StatelessWidget {
  const _EmptyBag({required this.order});

  final ShopOrder? order;

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<CatalogBloc>().state.items;
    final saved = context.read<PhoneVaultCubit>().resolveItems(shelf, context.watch<PhoneVaultCubit>().state.wishlistSkus);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (order != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: NavCard(
              icon: order!.fulfillment == 'StorePickup' ? Icons.qr_code_2 : Icons.local_shipping_outlined,
              title: 'Order ${order!.number}',
              subtitle: '${order!.pieces} pieces · ${formatRupee(order!.total)} · ${order!.hub}',
              onTap: () => Navigator.of(context).push(kapsonSlide(TrackingPage(order: order!))),
            ),
          ),
        EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'Your bag is empty',
          body: 'Pick a style and size. The nearest hub packs it as soon as you check out.',
          action: 'Start shopping',
          onAction: () => ShellScope.go(context, KapsonTab.shop, popToRoot: true),
        ),
        if (saved.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Text('From your wishlist', style: Theme.of(context).textTheme.titleLarge)),
          ProductRail(items: saved, keyPrefix: 'bagwish', onItemTap: (item, tag) => openProduct(context, item, heroTag: tag)),
        ],
      ],
    );
  }
}
