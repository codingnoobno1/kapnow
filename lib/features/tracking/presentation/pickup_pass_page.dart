import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../theme/kapson_theme.dart';

/// Click & Collect pass: the order number large enough to read across a counter.
class PickupPassPage extends StatelessWidget {
  const PickupPassPage({super.key, required this.order});

  final ShopOrder order;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final stores = context.watch<CatalogBloc>().state.stores.where((store) => store.name == order.hub);
    final store = stores.isEmpty ? null : stores.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Pickup pass')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: palette.ink, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                Text('CLICK & COLLECT', style: text.labelSmall?.copyWith(color: palette.gold)),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: SizedBox.square(dimension: 168, child: CustomPaint(painter: _PassPattern(order.number))),
                ),
                const SizedBox(height: 16),
                Text(order.number, style: TextStyle(color: palette.onInk, fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 2)),
                const SizedBox(height: 4),
                Text('${order.pieces} pieces · ${formatRupee(order.total)}', style: TextStyle(color: palette.onInk.withValues(alpha: 0.8))),
              ],
            ),
          ),
          const SizedBox(height: 18),
          KapsonCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconDisc(icon: Icons.storefront_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.hub, style: text.titleMedium),
                      if (store != null) ...[
                        Text('${store.address}, ${store.city} ${store.pincode}', style: text.bodySmall),
                        const SizedBox(height: 4),
                        Text('${store.hours} · ${store.phone}', style: text.bodySmall?.copyWith(color: palette.muted)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const NavCard(icon: Icons.badge_outlined, title: 'At the counter', subtitle: 'Show this pass and the phone number on your account.'),
          const NavCard(icon: Icons.checkroom_outlined, title: 'Try before you leave', subtitle: 'Fitting rooms are open for Click & Collect orders.'),
        ],
      ),
    );
  }
}

class _PassPattern extends CustomPainter {
  _PassPattern(this.seed);

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 21;
    final cell = size.width / cells;
    final paint = Paint()..color = const Color(0xFF111111);
    var hash = 7;
    for (final unit in seed.codeUnits) {
      hash = (hash * 131 + unit) & 0x7fffffff;
    }
    bool finder(int x, int y) {
      bool inBox(int ox, int oy) => x >= ox && x < ox + 7 && y >= oy && y < oy + 7;
      return inBox(0, 0) || inBox(cells - 7, 0) || inBox(0, cells - 7);
    }

    for (var y = 0; y < cells; y++) {
      for (var x = 0; x < cells; x++) {
        bool on;
        if (finder(x, y)) {
          final lx = x % (cells - 7) == x ? x : x - (cells - 7);
          final ly = y % (cells - 7) == y ? y : y - (cells - 7);
          on = lx == 0 || lx == 6 || ly == 0 || ly == 6 || (lx >= 2 && lx <= 4 && ly >= 2 && ly <= 4);
        } else {
          hash = (hash * 1103515245 + 12345) & 0x7fffffff;
          on = (hash >> 16) % 2 == 0;
        }
        if (on) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PassPattern oldDelegate) => oldDelegate.seed != seed;
}
