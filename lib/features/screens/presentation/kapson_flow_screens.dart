import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../core/routing/kapson_nav.dart';
import '../../../core/routing/kapson_screen_args.dart';
import '../../../core/routing/kapson_screen_id.dart';
import '../../../data/store_api.dart' show PlacedOrder, StoreApi;
import '../../../domain/catalog_filters.dart';
import '../../../shared/widgets/kapson_article_screen.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/pin_card.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../shop/bloc/product_bloc.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../local/phone_vault_cubit.dart';
import '../../stores/presentation/store_detail_page.dart';
import '../../stores/presentation/stores_page.dart';
import 'discovery_catalog_screen.dart';
import 'kapson_screen_context.dart';

Widget locationPermissionScreen(BuildContext context) => KapsonArticleScreen(
      title: 'Location helps the hub',
      kicker: 'Optional',
      body: 'Pincode stays the source of truth for 30-minute delivery. Location can suggest the nearest store for Click & Collect.',
      actions: [FilledButton(onPressed: () => openKapsonScreen(context, KapsonScreenId.pincodeEntry), child: const Text('Continue'))],
    );

Widget pincodeEntryScreen(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Pincode')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: BlocBuilder<CatalogBloc, CatalogState>(
            builder: (context, shelf) => PinCard(styleCount: shelf.items.length, storeCount: shelf.stores.length),
          ),
        ),
      ),
    );

Widget pincodeStatusScreen(BuildContext context, {required bool expectNow}) {
  final pin = context.watch<PincodeBloc>().state.result;
  final offers = pin?.offersNow == true;
  return KapsonArticleScreen(
    title: offers ? '30-minute delivery is on' : 'Click & Collect tonight',
    kicker: pin?.pincode ?? 'Pincode',
    body: pin?.message ?? 'Check a pincode on the previous screen.',
    actions: [
      if (expectNow == offers) FilledButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), child: const Text('Start shopping')),
      if (pin == null) OutlinedButton(onPressed: () => openKapsonScreen(context, KapsonScreenId.pincodeEntry), child: const Text('Check a pincode')),
    ],
  );
}

Widget searchEmptyScreen(BuildContext context) => KapsonArticleScreen(
      title: 'No matches',
      body: 'Try a broader keyword or remove a filter chip on the search screen.',
      actions: [FilledButton(onPressed: () => openKapsonScreen(context, KapsonScreenId.searchHome), child: const Text('Open search'))],
    );

Widget categoryBrowseScreen(BuildContext context) {
  final shelf = context.watch<CatalogBloc>().state;
  final categories = shelf.items.map((i) => i.category).where((c) => c.isNotEmpty).toSet().toList()..sort();
  return Scaffold(
    appBar: AppBar(title: const Text('Categories')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final cat in categories)
          NavCard(
            icon: Icons.checkroom_outlined,
            title: cat,
            subtitle: '${itemsByCategory(shelf.items, cat).length} styles',
            onTap: () => openKapsonScreen(context, KapsonScreenId.categoryStyles, args: KapsonScreenArgs(category: cat, categoryLabel: cat)),
          ),
      ],
    ),
  );
}

Widget categoryStylesScreen(BuildContext context, KapsonScreenArgs args) {
  final label = args.categoryLabel ?? args.category ?? 'Category';
  final items = itemsByCategory(context.read<CatalogBloc>().state.items, args.category ?? '');
  return DiscoveryCatalogScreen(title: label, items: items);
}

Widget sizePickerScreen(BuildContext context, KapsonScreenArgs args) {
  final item = kapsonItem(context, args);
  return Scaffold(
    appBar: AppBar(title: const Text('Choose size')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final size in item.sizes) KapsonChip(label: size, selected: false, onTap: () => Navigator.pop(context, size))],
        ),
      ],
    ),
  );
}

Widget sizeGuideScreen(BuildContext context) {
  final text = Theme.of(context).textTheme;
  const rows = [('S', '36–38', '30–32'), ('M', '38–40', '32–34'), ('L', '40–42', '34–36'), ('XL', '42–44', '36–38')];
  return Scaffold(
    appBar: AppBar(title: const Text('Size guide')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Use the size printed on your last purchase from this house. The hub picks exactly the size you confirm.', style: text.bodyMedium),
        const SizedBox(height: 16),
        KapsonCard(
          child: Table(
            children: [
              TableRow(children: [for (final h in const ['Size', 'Chest (in)', 'Waist (in)']) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(h, style: text.titleSmall))]),
              for (final row in rows) TableRow(children: [for (final cell in [row.$1, row.$2, row.$3]) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(cell))]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('Footwear follows UK sizes. Denim follows waist inches.', style: text.bodySmall),
      ],
    ),
  );
}

Widget fabricCareScreen(BuildContext context, KapsonScreenArgs args) {
  final item = kapsonItem(context, args);
  return KapsonArticleScreen(
    title: 'Fabric & care',
    kicker: item.name,
    body: item.care.isEmpty ? item.note : '${item.care}\n\n${item.note}',
    children: [
      if (item.fit.isNotEmpty) Text('Fit · ${item.fit}', style: Theme.of(context).textTheme.titleMedium),
      if (item.colourName.isNotEmpty) Text('Colour · ${item.colourName}', style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}

Widget hubPriceScreen(BuildContext context, KapsonScreenArgs args) {
  final item = kapsonItem(context, args);
  final pin = context.watch<PincodeBloc>().state.result;
  return BlocProvider(
    create: (context) => ProductBloc(context.read<StoreApi>(), item, hubCode: pin?.hub?.code)..add(const ProductOpened()),
    child: BlocBuilder<ProductBloc, ProductState>(
      builder: (context, state) {
        final priced = state.item;
        return KapsonArticleScreen(
          title: 'Hub price & stock',
          kicker: pin?.hub?.name ?? 'Check a hub pincode',
          body: '${formatRupee(priced.price)} · MRP ${formatRupee(priced.mrp)}\n\n${priced.note}',
        );
      },
    ),
  );
}

Widget storeAvailabilityScreen(BuildContext context) {
  final shelf = context.watch<CatalogBloc>().state;
  return Scaffold(
    appBar: AppBar(title: const Text('Store availability')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final store in shelf.stores)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StoreCard(store: store, onTap: () => Navigator.of(context).push(kapsonSlide(StoreDetailPage(store: store)))),
          ),
      ],
    ),
  );
}

Widget moreFromBrandScreen(BuildContext context, KapsonScreenArgs args) {
  final item = kapsonItem(context, args);
  final items = itemsByOwnership(context.read<CatalogBloc>().state.items, item.ownership, brandSlug: item.brandSlug);
  return DiscoveryCatalogScreen(title: 'More from ${item.brand}', items: items);
}

Widget bagEmptyScreen(BuildContext context) => KapsonArticleScreen(
      title: 'Your bag is empty',
      body: 'Featured styles from the kapson.com catalog appear on the shop home.',
      actions: [FilledButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), child: const Text('Shop now'))],
    );

Widget orderPlacingScreen(BuildContext context) => const KapsonArticleScreen(title: 'Placing order…', body: 'The store API confirms hub stock and returns the order number.');

Widget orderDetailScreen(BuildContext context, KapsonScreenArgs args) {
  final orders = context.watch<SessionBloc>().state.orders;
  final number = args.query;
  PlacedOrder? match;
  if (number == null) {
    match = orders.isEmpty ? null : orders.first;
  } else {
    for (final order in orders) {
      if (order.number == number) {
        match = order;
        break;
      }
    }
  }
  return KapsonArticleScreen(title: match?.number ?? 'Order', body: match == null ? 'No order loaded.' : '${match.fulfillment} · ${match.status} · ₹${match.total} · ${match.hub}');
}

Widget orderHelpScreen(BuildContext context) => const KapsonArticleScreen(title: 'Help with an order', body: 'Call the store phone on your receipt or open Orders after signing in for live order status.');

Widget hubCoverageScreen(BuildContext context) => const KapsonArticleScreen(
      title: 'Hub coverage',
      body: 'Elante serves 160002, 160003, 160020, and 160036 until 21:30. South Delhi dark store serves 110048, 110017, 110019, and 110024 until 22:30. Other pincodes use Click & Collect.',
    );

Widget storeMapScreen(BuildContext context) {
  final city = kapsonStore(context, const KapsonScreenArgs())?.city ?? 'your store';
  return KapsonArticleScreen(title: 'Store map', body: 'Map pins follow published store coordinates from kapson.com. $city opens in your maps app in a future build.');
}

Widget wishlistScreen(BuildContext context) {
  final vault = context.watch<PhoneVaultCubit>().state;
  final items = context.read<PhoneVaultCubit>().resolveItems(context.watch<CatalogBloc>().state.items, vault.wishlistSkus);
  return DiscoveryCatalogScreen(title: 'Wishlist', kicker: 'On this phone', items: items, emptyMessage: 'Tap the heart on a style to save it here.');
}

Widget recentlyViewedScreen(BuildContext context) {
  final vault = context.watch<PhoneVaultCubit>().state;
  final items = context.read<PhoneVaultCubit>().resolveItems(context.watch<CatalogBloc>().state.items, vault.recentSkus);
  return DiscoveryCatalogScreen(title: 'Recently viewed', items: items, emptyMessage: 'Styles you open appear here.');
}

Widget notificationSettingsScreen(BuildContext context) {
  final prefs = context.watch<PhoneVaultCubit>().state.notifications;
  final vault = context.read<PhoneVaultCubit>();
  return Scaffold(
    appBar: AppBar(title: const Text('Notifications')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KapsonCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile(title: const Text('Order updates'), subtitle: const Text('Confirmed, packed, handed over'), value: prefs.orderUpdates, onChanged: (v) => vault.updateNotifications(prefs.copyWith(orderUpdates: v))),
              const Divider(height: 1),
              SwitchListTile(title: const Text('Delivery ETA'), subtitle: const Text('When the rider is close'), value: prefs.deliveryEta, onChanged: (v) => vault.updateNotifications(prefs.copyWith(deliveryEta: v))),
              const Divider(height: 1),
              SwitchListTile(title: const Text('Offers'), subtitle: const Text('New arrivals and prices under MRP'), value: prefs.offers, onChanged: (v) => vault.updateNotifications(prefs.copyWith(offers: v))),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget appearanceScreen(BuildContext context) {
  final night = context.watch<ThemeBloc>().state.night;
  return Scaffold(
    appBar: AppBar(title: const Text('Appearance')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final option in const [(false, 'Atelier', 'The kapson.com stone palette'), (true, 'Night', 'Readable after cutoff')])
          NavCard(
            icon: option.$1 ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            title: option.$2,
            subtitle: option.$3,
            trailing: Icon(night == option.$1 ? Icons.radio_button_checked : Icons.radio_button_off),
            onTap: () {
              if (night != option.$1) context.read<ThemeBloc>().add(const ThemeToggled());
            },
          ),
      ],
    ),
  );
}

Widget aboutKapsonScreen(BuildContext context) => const KapsonArticleScreen(
      title: 'About KAPSON',
      kicker: 'North India · since 1989',
      body: 'Kapson is a multi-brand fashion house. KAPSONS NOW is the 30-minute delivery channel of kapson.com.',
    );

Widget helpLegalScreen(BuildContext context) => const KapsonArticleScreen(title: 'Help & legal', body: 'Checkout uses the kapson.com customer store API. Exchanges happen at any Kapson store with the tag on.');

Widget deliverySlotScreen(BuildContext context) {
  final pin = context.watch<PincodeBloc>().state.result;
  return KapsonArticleScreen(title: 'Delivery slot', body: 'Order before ${pin?.hub?.cutoff ?? 'cutoff'} IST for 30-minute delivery from ${pin?.hub?.name ?? 'the hub'}.');
}
