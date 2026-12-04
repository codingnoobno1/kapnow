import 'package:flutter/material.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_image.dart';
import '../../../theme/kapson_theme.dart';

enum DeliveryStep { hubAssignment, picking, rider, liveMap, handover, receipt, rate, missed }

extension DeliveryStepMap on DeliveryStep {
  static DeliveryStep forTrackIndex(int index) => switch (index) {
        0 => DeliveryStep.hubAssignment,
        1 => DeliveryStep.picking,
        2 => DeliveryStep.rider,
        3 => DeliveryStep.handover,
        _ => DeliveryStep.receipt,
      };

  String get title => switch (this) {
        DeliveryStep.hubAssignment => 'Hub assigned',
        DeliveryStep.picking => 'Picking & packing',
        DeliveryStep.rider => 'Rider on the way',
        DeliveryStep.liveMap => 'Live route',
        DeliveryStep.handover => 'Delivery code',
        DeliveryStep.receipt => 'Receipt',
        DeliveryStep.rate => 'Rate your delivery',
        DeliveryStep.missed => 'Help with delivery',
      };

  IconData get icon => switch (this) {
        DeliveryStep.hubAssignment => Icons.warehouse_outlined,
        DeliveryStep.picking => Icons.inventory_2_outlined,
        DeliveryStep.rider => Icons.two_wheeler,
        DeliveryStep.liveMap => Icons.map_outlined,
        DeliveryStep.handover => Icons.password,
        DeliveryStep.receipt => Icons.receipt_long_outlined,
        DeliveryStep.rate => Icons.star_outline,
        DeliveryStep.missed => Icons.support_agent,
      };

  DeliveryStep? get next => switch (this) {
        DeliveryStep.hubAssignment => DeliveryStep.picking,
        DeliveryStep.picking => DeliveryStep.rider,
        DeliveryStep.rider => DeliveryStep.liveMap,
        DeliveryStep.liveMap => DeliveryStep.handover,
        DeliveryStep.handover => DeliveryStep.receipt,
        DeliveryStep.receipt => DeliveryStep.rate,
        DeliveryStep.rate || DeliveryStep.missed => null,
      };
}

/// Four digits the rider asks for at the door, stable for an order number.
String handoverCode(String orderNumber) {
  var hash = 17;
  for (final unit in orderNumber.codeUnits) {
    hash = (hash * 31 + unit) % 1000003;
  }
  return (1000 + hash % 9000).toString();
}

class DeliveryStagePage extends StatelessWidget {
  const DeliveryStagePage({super.key, required this.order, required this.step, required this.now});

  final ShopOrder order;
  final DeliveryStep step;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final minutes = now.difference(order.placedAt).inMinutes;
    final next = step.next;
    return Scaffold(
      appBar: AppBar(title: Text(order.number)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              IconDisc(icon: step.icon, size: 56, inverted: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (step.index < 7) Text('STEP ${step.index + 1} OF 7', style: text.labelSmall),
                    Text(step.title, style: text.headlineMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ..._body(context, minutes),
        ],
      ),
      bottomNavigationBar: step == DeliveryStep.rate
          ? null
          : StickyActionBar(
              child: next == null
                  ? OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back to tracking'),
                    )
                  : FilledButton(
                      key: const Key('stage-next'),
                      style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: () => Navigator.of(context).pushReplacement(kapsonSlide(DeliveryStagePage(order: order, step: next, now: now))),
                      child: Text('Next: ${next.title}', style: TextStyle(color: palette.onInk)),
                    ),
            ),
    );
  }

  List<Widget> _body(BuildContext context, int minutes) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    switch (step) {
      case DeliveryStep.hubAssignment:
        return [
          Text('${order.hub} accepted your order and reserved the sizes you chose.', style: text.bodyLarge),
          const SizedBox(height: 16),
          KapsonCard(
            color: palette.stone,
            child: Column(children: [
              AmountRow(label: 'Hub', value: order.hub),
              AmountRow(label: 'Deliver to', value: order.pincode),
              AmountRow(label: 'Placed', value: _clock(order.placedAt)),
            ]),
          ),
        ];
      case DeliveryStep.picking:
        return [
          Text('The hub team picks each piece, checks the tag, and folds it flat.', style: text.bodyLarge),
          const SizedBox(height: 16),
          for (final line in order.lines)
            KapsonCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 48, height: 64, child: ProductImage(item: line.item))),
                  const SizedBox(width: 12),
                  Expanded(child: Text('${line.item.name}\nSize ${line.size} · Qty ${line.qty}', style: text.bodyMedium?.copyWith(color: palette.ink))),
                  Icon(minutes >= 3 ? Icons.check_circle : Icons.hourglass_top, color: minutes >= 3 ? palette.gold : palette.muted),
                ],
              ),
            ),
        ];
      case DeliveryStep.rider:
        return [
          Text('A KAPSONS NOW rider has your sealed bag and is riding from ${order.hub}.', style: text.bodyLarge),
          const SizedBox(height: 16),
          NavCard(icon: Icons.map_outlined, title: 'Follow the route', subtitle: 'See how far the rider is', onTap: () => Navigator.of(context).push(kapsonSlide(DeliveryStagePage(order: order, step: DeliveryStep.liveMap, now: now)))),
          NavCard(icon: Icons.password, title: 'Keep your code ready', subtitle: 'The rider asks for it at the door', onTap: () => Navigator.of(context).push(kapsonSlide(DeliveryStagePage(order: order, step: DeliveryStep.handover, now: now)))),
        ];
      case DeliveryStep.liveMap:
        final progress = ((minutes - 10) / 18).clamp(0.0, 1.0);
        return [
          ClipRRect(
            borderRadius: kapsonCardRadius,
            child: AspectRatio(
              aspectRatio: 1,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => CustomPaint(painter: _RoutePainter(progress: value, palette: palette)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            progress == 0 ? 'The rider leaves the hub once packing is done.' : (progress >= 1 ? 'The rider is at your door.' : 'About ${(30 - minutes).clamp(1, 30)} minutes away.'),
            style: text.titleMedium,
          ),
          const SizedBox(height: 6),
          Text('${order.hub} → ${order.pincode}. Refresh tracking for the latest stage.', style: text.bodyMedium),
        ];
      case DeliveryStep.handover:
        final code = handoverCode(order.number);
        return [
          Text('Share this code with the rider only when the bag is in your hands.', style: text.bodyLarge),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 26),
            decoration: BoxDecoration(color: palette.ink, borderRadius: kapsonCardRadius),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final digit in code.split(''))
                  Container(
                    key: const Key('handover-digit'),
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 52,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: palette.onInk.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: palette.gold.withValues(alpha: 0.6))),
                    child: Text(digit, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: palette.onInk)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Check the tags before you share it. Returns go through the store.', style: text.bodySmall),
        ];
      case DeliveryStep.receipt:
        return [
          KapsonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('KAPSON · ${order.hub}', style: text.labelSmall),
                const SizedBox(height: 4),
                Text('Order ${order.number}', style: text.titleMedium),
                Text(_clock(order.placedAt), style: text.bodySmall),
                const Divider(height: 22),
                for (final line in order.lines) AmountRow(label: '${line.item.name} · ${line.size} × ${line.qty}', value: formatRupee(line.lineTotal)),
                const Divider(height: 22),
                AmountRow(label: 'Order value', value: formatRupee(order.total), strong: true),
                const SizedBox(height: 6),
                Text('The tax invoice comes from the store with the order.', style: text.bodySmall?.copyWith(color: palette.muted)),
              ],
            ),
          ),
        ];
      case DeliveryStep.rate:
        return [_RateForm(orderNumber: order.number)];
      case DeliveryStep.missed:
        return [
          Text('Pick what happened and we will point you to the fastest fix.', style: text.bodyLarge),
          const SizedBox(height: 16),
          NavCard(icon: Icons.phone_missed_outlined, title: 'I missed the rider', subtitle: 'The rider tries once more, then the bag returns to ${order.hub}.'),
          NavCard(icon: Icons.storefront_outlined, title: 'Collect it instead', subtitle: 'Visit ${order.hub} with order ${order.number}.'),
          NavCard(icon: Icons.swap_horiz, title: 'Wrong size or piece', subtitle: 'Exchanges happen at any Kapson store with the tag on.'),
        ];
    }
  }

  static String _clock(DateTime time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} · ${time.day}/${time.month}/${time.year}';
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.progress, required this.palette});

  final double progress;
  final KapsonPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.studio);
    final grid = Paint()
      ..color = palette.line
      ..strokeWidth = 1;
    for (var i = 1; i < 8; i++) {
      final d = size.width * i / 8;
      canvas.drawLine(Offset(d, 0), Offset(d, size.height), grid);
      canvas.drawLine(Offset(0, d), Offset(size.width, d), grid);
    }
    final start = Offset(size.width * 0.16, size.height * 0.8);
    final end = Offset(size.width * 0.82, size.height * 0.2);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(size.width * 0.2, size.height * 0.35, size.width * 0.7, size.height * 0.7, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.muted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = palette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(start, 10, Paint()..color = palette.ink);
    canvas.drawCircle(end, 12, Paint()..color = palette.gold);
    final rider = metric.getTangentForOffset(metric.length * progress)?.position ?? start;
    canvas.drawCircle(rider, 14, Paint()..color = palette.canvas);
    canvas.drawCircle(rider, 9, Paint()..color = palette.gold);
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.palette != palette;
}

class _RateForm extends StatefulWidget {
  const _RateForm({required this.orderNumber});

  final String orderNumber;

  @override
  State<_RateForm> createState() => _RateFormState();
}

class _RateFormState extends State<_RateForm> {
  int _stars = 0;
  final _tags = <String>{};

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How was order ${widget.orderNumber}?', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                key: Key('star-$i'),
                iconSize: 40,
                onPressed: () => setState(() => _stars = i),
                icon: Icon(i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded, color: i <= _stars ? palette.gold : palette.line),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in const ['On time', 'Neatly packed', 'Polite rider', 'Right size', 'Late', 'Damaged box'])
              KapsonChip(label: tag, selected: _tags.contains(tag), onTap: () => setState(() => _tags.contains(tag) ? _tags.remove(tag) : _tags.add(tag))),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('rate-submit'),
          style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: _stars == 0
              ? null
              : () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(behavior: SnackBarBehavior.floating, content: Text('Thanks. Your rating stays on this phone.')));
                  Navigator.of(context).pop();
                },
          child: const Text('Submit rating'),
        ),
      ],
    );
  }
}
