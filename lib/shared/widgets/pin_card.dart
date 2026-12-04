import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/store_api.dart';
import '../../shop/bloc/pincode_bloc.dart';
import '../../theme/kapson_theme.dart';
import 'kapson_ui.dart';

class PinCard extends StatefulWidget {
  const PinCard({super.key, required this.styleCount, required this.storeCount, this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 8)});

  final int styleCount;
  final int storeCount;
  final EdgeInsetsGeometry padding;

  @override
  State<PinCard> createState() => _PinCardState();
}

class _PinCardState extends State<PinCard> {
  late final _pin = TextEditingController(text: context.read<PincodeBloc>().state.result?.pincode ?? '');

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _check() {
    FocusScope.of(context).unfocus();
    context.read<PincodeBloc>().add(PincodeSubmitted(_pin.text));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final gate = context.watch<PincodeBloc>().state;
    final pin = gate.result;
    return Padding(
      padding: widget.padding,
      child: KapsonCard(
        color: palette.stone,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconDisc(icon: Icons.location_on_outlined, size: 34),
                const SizedBox(width: 10),
                Expanded(child: Text('Where should we deliver?', style: Theme.of(context).textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('pincode'),
                    controller: _pin,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    onSubmitted: (_) => _check(),
                    decoration: InputDecoration(
                      hintText: 'Enter 6-digit pincode',
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: palette.canvas,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: palette.line)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: palette.line)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('pincode-check'),
                  style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: gate.checking ? null : _check,
                  child: Text(gate.checking ? 'Checking…' : 'Check'),
                ),
              ],
            ),
            if (gate.error != null) ...[
              const SizedBox(height: 8),
              Text(gate.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: pin == null ? const SizedBox(width: double.infinity) : Padding(padding: const EdgeInsets.only(top: 12), child: PinStatusBanner(pin: pin)),
            ),
            const SizedBox(height: 10),
            Text(
              '${widget.styleCount} styles · ${widget.storeCount} stores · kapson.com catalog',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class PinStatusBanner extends StatelessWidget {
  const PinStatusBanner({super.key, required this.pin});

  final PinCheck pin;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final now = pin.offersNow;
    final hub = pin.hub;
    final title = now
        ? '30-minute delivery from ${hub?.name ?? 'your hub'}'
        : pin.serviceable
            ? '${hub?.name ?? 'Hub'} · Click & Collect tonight'
            : 'Click & Collect only';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: now ? palette.ink : palette.studio, borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(now ? Icons.bolt : Icons.storefront_outlined, color: now ? palette.gold : palette.ink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: now ? palette.onInk : palette.ink)),
                const SizedBox(height: 4),
                Text(
                  pin.message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: now ? palette.onInk.withValues(alpha: 0.85) : palette.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
