import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/media/editorial_assets.dart';
import '../../../data/store_api.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../theme/kapson_theme.dart';

class StoresPreviewSection extends StatelessWidget {
  const StoresPreviewSection({super.key, required this.stores, required this.onOpenStores, this.onUsePincode});

  final List<StoreStop> stores;
  final VoidCallback onOpenStores;
  final void Function(String pincode)? onUsePincode;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final interior = EditorialAssets.url(context, EditorialAssets.storeInterior);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (interior.startsWith('http'))
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.network(interior, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Live store list', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text('${stores.length} stores on kapson.com', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Published store records from the website. Hubs offer KAPSONS NOW; others are Click & Collect.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onOpenStores, child: const Text('Open the store list')),
            ],
          ),
        ),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          itemCount: stores.length.clamp(0, 6),
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final store = stores[index];
            return _StoreCard(store: store, palette: palette, onUse: onUsePincode);
          },
        ),
      ],
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store, required this.palette, this.onUse});

  final StoreStop store;
  final KapsonPalette palette;
  final void Function(String pincode)? onUse;

  @override
  Widget build(BuildContext context) {
    final tag = store.isHub ? 'KAPSONS NOW hub' : (store.clickAndCollect ? 'Click & Collect' : 'Store');
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.stone, border: Border.all(color: palette.line)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${store.city.toUpperCase()} · ${store.state}', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text(store.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(store.address, style: Theme.of(context).textTheme.bodyMedium),
            Text('${store.pincode} · ${store.hours}', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(tag, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                context.read<PincodeBloc>().add(PincodeSubmitted(store.pincode));
                onUse?.call(store.pincode);
              },
              child: Text('Use ${store.pincode}'),
            ),
          ],
        ),
      ),
    );
  }
}