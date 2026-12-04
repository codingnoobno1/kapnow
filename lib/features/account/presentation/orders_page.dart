import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../data/store_api.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../tracking/presentation/pickup_pass_page.dart';
import '../../tracking/presentation/tracking_page.dart';
import 'sign_in_page.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SessionBloc>().state;
    final latest = context.watch<BagBloc>().state.order;
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: RefreshIndicator(
        color: palette.ink,
        onRefresh: () async => context.read<SessionBloc>().add(const SessionOrdersRefreshed()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (latest != null) ...[
              Text('On this phone', style: text.titleMedium),
              const SizedBox(height: 8),
              NavCard(
                icon: latest.fulfillment == 'StorePickup' ? Icons.qr_code_2 : Icons.local_shipping_outlined,
                title: latest.number,
                subtitle: '${latest.pieces} pieces · ${formatRupee(latest.total)} · ${latest.hub}',
                onTap: () => Navigator.of(context).push(kapsonSlide(latest.fulfillment == 'StorePickup' ? PickupPassPage(order: latest) : TrackingPage(order: latest))),
              ),
              const SizedBox(height: 12),
            ],
            if (!account.signedIn)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Your kapson.com orders',
                body: 'Sign in to see every order placed with your customer account.',
                action: 'Sign in',
                onAction: () => Navigator.of(context).push(kapsonSlide(const SignInPage())),
              )
            else if (account.orders.isEmpty)
              const EmptyState(icon: Icons.receipt_long_outlined, title: 'No orders yet', body: 'Orders you place appear here with their status.')
            else ...[
              Text('Account orders', style: text.titleMedium),
              const SizedBox(height: 8),
              for (final order in account.orders) _OrderCard(order: order),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final pickup = order.fulfillment == 'StorePickup';
    return KapsonCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(order.number, style: text.titleMedium)),
              KapsonBadge(label: order.status.toUpperCase(), gold: order.status.toLowerCase().contains('deliver') || order.status.toLowerCase().contains('ready')),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(pickup ? Icons.storefront_outlined : Icons.bolt, size: 16, color: palette.muted),
              const SizedBox(width: 6),
              Expanded(child: Text(pickup ? 'Click & Collect · ${order.hub}' : '30-minute delivery · ${order.pincode}', style: text.bodySmall)),
              Text(formatRupee(order.total), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
