import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_image.dart';
import '../../../shop/bloc/tracking_bloc.dart';
import '../../../theme/kapson_theme.dart';
import 'delivery_stage_page.dart';

class TrackingPage extends StatelessWidget {
  const TrackingPage({super.key, required this.order, this.clock});

  final ShopOrder order;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => TrackingBloc(order, clock: clock),
        child: const _TrackingView(),
      );
}

class _TrackingView extends StatelessWidget {
  const _TrackingView();

  void _open(BuildContext context, DeliveryStep step) {
    final state = context.read<TrackingBloc>().state;
    Navigator.of(context).push(kapsonSlide(DeliveryStagePage(order: state.order, step: step, now: state.now)));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TrackingBloc>().state;
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final minutes = state.now.difference(state.order.placedAt).inMinutes;
    final remaining = (30 - minutes).clamp(0, 30);
    final index = state.stages.indexWhere((stage) => stage.current);
    final delivered = index == state.stages.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track order'),
        actions: [
          IconButton(
            key: const Key('refresh-track'),
            tooltip: 'Refresh status',
            onPressed: () => context.read<TrackingBloc>().add(const TrackingRefreshRequested()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: palette.ink,
        onRefresh: () async => context.read<TrackingBloc>().add(const TrackingRefreshRequested()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: palette.ink, borderRadius: kapsonCardRadius),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ORDER ${state.order.number}', style: text.labelSmall?.copyWith(color: palette.gold)),
                  const SizedBox(height: 8),
                  Text(state.current.title, style: text.headlineMedium?.copyWith(color: palette.onInk)),
                  const SizedBox(height: 4),
                  Text(
                    delivered ? 'Handed over. Enjoy your new piece.' : 'Arriving in about $remaining min · ${state.order.hub}',
                    style: text.bodyMedium?.copyWith(color: palette.onInk.withValues(alpha: 0.85)),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: (index + 1) / state.stages.length),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => LinearProgressIndicator(value: value, minHeight: 6, color: palette.gold, backgroundColor: palette.onInk.withValues(alpha: 0.18)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _QuickAction(icon: Icons.map_outlined, label: 'Live map', onTap: () => _open(context, DeliveryStep.liveMap))),
                const SizedBox(width: 10),
                Expanded(child: _QuickAction(icon: Icons.password, label: 'Delivery code', onTap: () => _open(context, DeliveryStep.handover))),
                const SizedBox(width: 10),
                Expanded(child: _QuickAction(icon: Icons.receipt_long_outlined, label: 'Receipt', onTap: () => _open(context, DeliveryStep.receipt))),
              ],
            ),
            const SizedBox(height: 18),
            Text('Journey', style: text.titleLarge),
            const SizedBox(height: 10),
            KapsonCard(
              padding: const EdgeInsets.fromLTRB(14, 16, 8, 0),
              child: Column(
                children: [
                  for (var i = 0; i < state.stages.length; i++)
                    _StageRow(
                      stage: state.stages[i],
                      last: i == state.stages.length - 1,
                      onTap: () => _open(context, DeliveryStepMap.forTrackIndex(i)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('In this order', style: text.titleLarge),
            const SizedBox(height: 10),
            KapsonCard(
              child: Column(
                children: [
                  for (final line in state.order.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 44, height: 58, child: ProductImage(item: line.item))),
                          const SizedBox(width: 12),
                          Expanded(child: Text('${line.item.name}\nSize ${line.size} · Qty ${line.qty}', style: text.bodySmall?.copyWith(color: palette.ink))),
                          Text(formatRupee(line.lineTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  AmountRow(label: '${state.order.pieces} pieces', value: formatRupee(state.order.total), strong: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NavCard(icon: Icons.support_agent, title: 'Help with this order', subtitle: 'Missed the rider or need to change something?', onTap: () => _open(context, DeliveryStep.missed)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => KapsonCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: context.kapson.ink),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage, required this.last, required this.onTap});

  final TrackingStage stage;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final mark = stage.current ? palette.gold : (stage.done ? palette.ink : palette.line);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    width: stage.current ? 18 : 14,
                    height: stage.current ? 18 : 14,
                    decoration: BoxDecoration(color: mark, shape: BoxShape.circle, border: stage.current ? Border.all(color: palette.gold.withValues(alpha: 0.35), width: 4) : null),
                    child: stage.done && !stage.current ? Icon(Icons.check, size: 10, color: palette.onInk) : null,
                  ),
                  if (!last) Expanded(child: Container(width: 2, color: stage.done ? palette.ink : palette.line)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stage.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: stage.done ? palette.ink : palette.muted)),
                    const SizedBox(height: 2),
                    Text(stage.detail, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: palette.muted),
          ],
        ),
      ),
    );
  }
}
