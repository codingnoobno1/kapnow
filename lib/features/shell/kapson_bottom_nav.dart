import 'package:flutter/material.dart';

import '../../theme/kapson_theme.dart';

enum KapsonTab { shop, catalog, stores, bag, account }

class KapsonBottomNav extends StatelessWidget {
  const KapsonBottomNav({super.key, required this.current, required this.onSelect, this.bagCount = 0});

  final KapsonTab current;
  final void Function(KapsonTab tab) onSelect;
  final int bagCount;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: palette.line))),
      child: NavigationBar(
        height: 64,
        backgroundColor: palette.canvas,
        indicatorColor: palette.studio,
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: current.index,
        onDestinationSelected: (index) => onSelect(KapsonTab.values[index]),
        destinations: [
          const NavigationDestination(key: Key('tab-shop'), icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Shop'),
          const NavigationDestination(key: Key('tab-catalog'), icon: Icon(Icons.search), selectedIcon: Icon(Icons.manage_search), label: 'Search'),
          const NavigationDestination(key: Key('tab-stores'), icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Stores'),
          NavigationDestination(
            key: const Key('tab-bag'),
            icon: Badge(isLabelVisible: bagCount > 0, label: Text('$bagCount'), child: const Icon(Icons.shopping_bag_outlined)),
            selectedIcon: Badge(isLabelVisible: bagCount > 0, label: Text('$bagCount'), child: const Icon(Icons.shopping_bag)),
            label: 'Bag',
          ),
          const NavigationDestination(key: Key('tab-account'), icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
