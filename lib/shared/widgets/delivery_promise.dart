import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shop/bloc/catalog_bloc.dart';
import '../../shop/bloc/pincode_bloc.dart';
import '../../theme/kapson_theme.dart';
import 'kapson_ui.dart';
import 'pin_card.dart';

Future<void> showPincodeSheet(BuildContext context) => showKapsonSheet<void>(
      context,
      (sheetContext) => BlocListener<PincodeBloc, PincodeState>(
        listenWhen: (previous, next) => next.result != null && previous.result != next.result,
        listener: (_, __) => Future<void>.delayed(const Duration(milliseconds: 900), () {
          if (sheetContext.mounted) Navigator.of(sheetContext).maybePop();
        }),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHeader(title: 'Delivery pincode'),
            BlocBuilder<CatalogBloc, CatalogState>(
              builder: (context, shelf) => PinCard(
                styleCount: shelf.items.length,
                storeCount: shelf.stores.length,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              ),
            ),
          ],
        ),
      ),
    );

/// One line that answers "when does it arrive?" and opens the pincode sheet.
class DeliveryPromiseCard extends StatelessWidget {
  const DeliveryPromiseCard({super.key, this.margin = EdgeInsets.zero});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final gate = context.watch<PincodeBloc>().state;
    final pin = gate.result;
    final now = pin?.offersNow == true;
    final title = pin == null
        ? 'Check delivery for your pincode'
        : now
            ? 'Arrives in 30 minutes'
            : 'Click & Collect at a Kapson store';
    final detail = pin == null
        ? '30-minute delivery runs from the Elante and South Delhi hubs.'
        : now
            ? 'To ${pin.pincode} from ${pin.hub?.name ?? 'the hub'} · order before ${pin.hub?.cutoff ?? 'cutoff'}'
            : 'Delivering to ${pin.pincode} opens when a hub serves it.';
    return KapsonCard(
      key: const Key('delivery-promise'),
      margin: margin,
      color: now ? palette.ink : palette.stone,
      borderColor: now ? palette.ink : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => showPincodeSheet(context),
      child: Row(
        children: [
          Icon(now ? Icons.bolt : (pin == null ? Icons.location_on_outlined : Icons.storefront_outlined), color: now ? palette.gold : palette.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: now ? palette.onInk : palette.ink)),
                const SizedBox(height: 2),
                Text(detail, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: now ? palette.onInk.withValues(alpha: 0.8) : palette.muted)),
              ],
            ),
          ),
          Text(pin == null ? 'Check' : 'Change', style: TextStyle(color: now ? palette.gold : palette.ink, fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
        ],
      ),
    );
  }
}
