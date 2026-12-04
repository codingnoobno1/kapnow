import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/kapson_route.dart';
import '../../../data/store_api.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';
import 'store_detail_page.dart';

class StoresPage extends StatefulWidget {
  const StoresPage({super.key, this.pickPreferred = false});

  /// Opens as the preferred-store chooser from the account tab.
  final bool pickPreferred;

  @override
  State<StoresPage> createState() => _StoresPageState();
}

class _StoresPageState extends State<StoresPage> {
  String? _city;

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<CatalogBloc>().state;
    final preferred = context.watch<SessionBloc>().state.session?.preferredStore;
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final cities = shelf.stores.map((store) => store.city).toSet().toList()..sort();
    final stores = shelf.stores.where((store) => _city == null || store.city == _city).toList();
    final hubs = shelf.stores.where((store) => store.isHub).length;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.of(context).canPop(),
        title: Text(widget.pickPreferred ? 'Preferred store' : 'Stores'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: palette.ink, borderRadius: kapsonCardRadius),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('KAPSON SINCE 1989', style: text.labelSmall?.copyWith(color: palette.gold)),
                        const SizedBox(height: 6),
                        Text('${shelf.stores.length} stores · $hubs delivery hubs', style: text.titleLarge?.copyWith(color: palette.onInk)),
                        const SizedBox(height: 4),
                        Text('Try on, collect, or get it in 30 minutes from a hub.', style: text.bodySmall?.copyWith(color: palette.onInk.withValues(alpha: 0.8))),
                      ],
                    ),
                  ),
                  Icon(Icons.storefront, color: palette.gold, size: 40),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              children: [
                KapsonChip(label: 'All cities', selected: _city == null, onTap: () => setState(() => _city = null)),
                for (final city in cities)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: KapsonChip(label: city, selected: _city == city, onTap: () => setState(() => _city = city)),
                  ),
              ],
            ),
          ),
          if (!widget.pickPreferred)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: _HubCoverageCard(),
            ),
          for (final store in stores)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: StoreCard(
                store: store,
                preferred: store.code == preferred,
                onTap: () => Navigator.of(context).push(kapsonSlide(StoreDetailPage(store: store))),
              ),
            ),
        ],
      ),
    );
  }
}

class StoreCard extends StatelessWidget {
  const StoreCard({super.key, required this.store, required this.onTap, this.preferred = false});

  final StoreStop store;
  final VoidCallback onTap;
  final bool preferred;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    return KapsonCard(
      key: Key('store-${store.code}'),
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 86,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: store.isHub ? [palette.ink, palette.inkSoft] : [palette.studio, palette.stone],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(store.city.toUpperCase(), style: text.labelSmall?.copyWith(color: store.isHub ? palette.gold : palette.gold)),
                ),
                if (preferred) const Padding(padding: EdgeInsets.only(right: 6), child: KapsonBadge(label: 'PREFERRED', gold: true)),
                if (store.isHub) KapsonBadge(label: '30-MIN HUB', light: true),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(store.name, style: text.titleLarge?.copyWith(fontSize: 19)),
                const SizedBox(height: 4),
                Text('${store.address} · ${store.pincode}', style: text.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _Meta(icon: Icons.schedule, label: store.hours),
                    if (store.clickAndCollect) const _Meta(icon: Icons.shopping_bag_outlined, label: 'Click & Collect'),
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

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 14, color: context.kapson.muted), const SizedBox(width: 4), Text(label, style: TextStyle(fontSize: 12, color: context.kapson.inkSoft))],
      );
}

class _HubCoverageCard extends StatelessWidget {
  const _HubCoverageCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget area(String hub, String cutoff, List<String> pins) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$hub · until $cutoff', style: text.titleSmall),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final pin in pins) KapsonBadge(label: pin, light: true)]),
            ],
          ),
        );
    return KapsonCard(
      color: context.kapson.stone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [const Icon(Icons.bolt), const SizedBox(width: 8), Expanded(child: Text('30-minute delivery areas', style: text.titleMedium))]),
          area('Elante hub', '21:30', const ['160002', '160003', '160020', '160036']),
          area('South Delhi dark store', '22:30', const ['110048', '110017', '110019', '110024']),
        ],
      ),
    );
  }
}
