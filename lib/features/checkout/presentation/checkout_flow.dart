import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/rupee.dart';
import '../../../core/navigation/kapson_route.dart';
import '../../../data/store_api.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/delivery_promise.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_image.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/checkout_bloc.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../account/presentation/sign_in_page.dart';
import '../../local/phone_vault_cubit.dart';
import '../../shell/app_shell.dart';
import '../../shell/kapson_bottom_nav.dart';
import '../../tracking/presentation/pickup_pass_page.dart';
import '../../tracking/presentation/tracking_page.dart';

/// Opens the one checkout path: delivery mode, then an address or a pickup
/// store, then review. The draft lives in one [CheckoutBloc] shared by every step.
void startCheckout(BuildContext context) {
  final pin = context.read<PincodeBloc>().state.result;
  Navigator.of(context).push(kapsonSlide(BlocProvider(
    create: (context) => CheckoutBloc(context.read<StoreApi>())..add(CheckoutStarted(pin)),
    child: const DeliveryModePage(),
  )));
}

Widget checkoutStep(BuildContext context, Widget page) => BlocProvider(
      create: (context) => CheckoutBloc(context.read<StoreApi>())..add(CheckoutStarted(context.read<PincodeBloc>().state.result)),
      child: page,
    );

void _next(BuildContext context, Widget page) =>
    Navigator.of(context).push(kapsonSlide(BlocProvider.value(value: context.read<CheckoutBloc>(), child: page)));

class CheckoutStepper extends StatelessWidget {
  const CheckoutStepper({super.key, required this.step, required this.secondLabel});

  final int step;
  final String secondLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final labels = ['Delivery', secondLabel, 'Review'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 4,
                    decoration: BoxDecoration(color: i <= step ? palette.ink : palette.line, borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${i + 1}. ${labels[i]}',
                    style: TextStyle(fontSize: 12, fontWeight: i == step ? FontWeight.w700 : FontWeight.w500, color: i <= step ? palette.ink : palette.muted),
                  ),
                ],
              ),
            ),
            if (i < labels.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

ButtonStyle _bigButton() => FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));

class DeliveryModePage extends StatelessWidget {
  const DeliveryModePage({super.key});

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutBloc>().state;
    final pin = context.watch<PincodeBloc>().state.result;
    final bag = context.watch<BagBloc>().state;
    final offersNow = pin?.offersNow == true;
    final text = Theme.of(context).textTheme;
    return BlocListener<PincodeBloc, PincodeState>(
      listenWhen: (previous, next) => previous.result != next.result,
      listener: (context, state) => context.read<CheckoutBloc>().add(CheckoutStarted(state.result)),
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: ListView(
          children: [
            CheckoutStepper(step: 0, secondLabel: checkout.mode == FulfillmentMode.kapsonsNow ? 'Address' : 'Store'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('How would you like it?', style: text.headlineMedium?.copyWith(fontSize: 24)),
                  const SizedBox(height: 14),
                  _ModeCard(
                    key: const Key('mode-now'),
                    icon: Icons.bolt,
                    title: '30-minute delivery',
                    detail: offersNow
                        ? 'From ${pin!.hub?.name ?? 'the hub'} to ${pin.pincode}. Order before ${pin.hub?.cutoff ?? 'cutoff'}.'
                        : pin == null
                            ? 'Check your pincode to unlock hub delivery.'
                            : 'Not open for ${pin.pincode} right now.',
                    price: offersNow ? (estimatedShipping(FulfillmentMode.kapsonsNow, bag.total) == 0 ? 'Free' : formatRupee(199)) : null,
                    selected: checkout.mode == FulfillmentMode.kapsonsNow,
                    enabled: offersNow,
                    onTap: () => context.read<CheckoutBloc>().add(const CheckoutModeChosen(FulfillmentMode.kapsonsNow)),
                  ),
                  _ModeCard(
                    key: const Key('mode-collect'),
                    icon: Icons.storefront_outlined,
                    title: 'Click & Collect',
                    detail: 'Pick it up at a Kapson store. We hold it under your order number.',
                    price: 'Free',
                    selected: checkout.mode == FulfillmentMode.clickAndCollect,
                    enabled: true,
                    onTap: () => context.read<CheckoutBloc>().add(const CheckoutModeChosen(FulfillmentMode.clickAndCollect)),
                  ),
                  const SizedBox(height: 6),
                  const DeliveryPromiseCard(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: StickyActionBar(
          child: FilledButton(
            key: const Key('checkout-continue'),
            style: _bigButton(),
            onPressed: () => _next(context, checkout.mode == FulfillmentMode.kapsonsNow ? const AddressPage() : const PickupStorePage()),
            child: Text(checkout.mode == FulfillmentMode.kapsonsNow ? 'Continue to address' : 'Choose a pickup store'),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.price,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String? price;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: KapsonCard(
        margin: const EdgeInsets.only(bottom: 12),
        selected: selected && enabled,
        onTap: enabled ? onTap : () => showPincodeSheet(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconDisc(icon: icon, inverted: selected && enabled),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
                      if (price != null) Text(price!, style: TextStyle(fontWeight: FontWeight.w700, color: price == 'Free' ? palette.gold : palette.ink)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(selected && enabled ? Icons.radio_button_checked : Icons.radio_button_off, color: selected && enabled ? palette.ink : palette.line),
          ],
        ),
      ),
    );
  }
}

class AddressPage extends StatefulWidget {
  const AddressPage({super.key});

  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage> {
  final _line = TextEditingController();
  final _city = TextEditingController();
  String _label = 'Home';
  bool _adding = false;
  String? _error;

  @override
  void dispose() {
    _line.dispose();
    _city.dispose();
    super.dispose();
  }

  void _save(String pincode) {
    if (_line.text.trim().length < 5 || _city.text.trim().length < 2) {
      setState(() => _error = 'Enter the house, street, and city so the rider can find you.');
      return;
    }
    final address = SavedAddress(label: _label, line1: _line.text.trim(), city: _city.text.trim(), pincode: pincode);
    context.read<PhoneVaultCubit>().addAddress(address);
    context.read<CheckoutBloc>().add(CheckoutAddressChosen(address));
    setState(() {
      _adding = false;
      _error = null;
    });
    _line.clear();
    _city.clear();
    _next(context, const ReviewPage());
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final pin = context.watch<PincodeBloc>().state.result;
    final pincode = pin?.pincode ?? '';
    final checkout = context.watch<CheckoutBloc>().state;
    final addresses = context.watch<PhoneVaultCubit>().state.addresses;
    final showForm = _adding || addresses.isEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery address')),
      body: ListView(
        children: [
          const CheckoutStepper(step: 1, secondLabel: 'Address'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Where should the rider come?', style: text.headlineMedium?.copyWith(fontSize: 24)),
                const SizedBox(height: 6),
                Text('30-minute delivery covers pincode $pincode.', style: text.bodyMedium),
                const SizedBox(height: 14),
                for (final address in addresses)
                  _AddressCard(
                    address: address,
                    selected: checkout.address == address,
                    inArea: address.pincode == pincode,
                    onTap: () => context.read<CheckoutBloc>().add(CheckoutAddressChosen(address)),
                  ),
                if (!showForm)
                  OutlinedButton.icon(
                    key: const Key('address-add'),
                    onPressed: () => setState(() => _adding = true),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Add a new address'),
                  ),
                if (showForm)
                  KapsonCard(
                    color: palette.stone,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('New address', style: text.titleMedium),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final label in const ['Home', 'Work', 'Other'])
                              KapsonChip(label: label, selected: _label == label, onTap: () => setState(() => _label = label)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('address-line'),
                          controller: _line,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'House, street, landmark', prefixIcon: Icon(Icons.home_outlined)),
                        ),
                        TextField(
                          key: const Key('address-city'),
                          controller: _city,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_city_outlined)),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.pin_drop_outlined, size: 18, color: palette.muted),
                            const SizedBox(width: 8),
                            Expanded(child: Text('Pincode $pincode', style: text.bodyMedium?.copyWith(color: palette.ink))),
                            TextButton(onPressed: () => showPincodeSheet(context), child: const Text('Change')),
                          ],
                        ),
                        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: 8),
                        FilledButton(key: const Key('address-save'), style: _bigButton(), onPressed: () => _save(pincode), child: const Text('Save and continue')),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: showForm
          ? null
          : StickyActionBar(
              child: FilledButton(
                key: const Key('address-continue'),
                style: _bigButton(),
                onPressed: checkout.address == null || checkout.address!.pincode != pincode ? null : () => _next(context, const ReviewPage()),
                child: const Text('Deliver here'),
              ),
            ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.selected, required this.inArea, required this.onTap});

  final SavedAddress address;
  final bool selected;
  final bool inArea;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Opacity(
      opacity: inArea ? 1 : 0.5,
      child: KapsonCard(
        margin: const EdgeInsets.only(bottom: 10),
        selected: selected && inArea,
        onTap: inArea ? onTap : null,
        child: Row(
          children: [
            IconDisc(icon: address.label == 'Work' ? Icons.work_outline : Icons.home_outlined, inverted: selected && inArea),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(address.label, style: Theme.of(context).textTheme.titleMedium),
                  Text(address.summary, style: Theme.of(context).textTheme.bodySmall),
                  if (!inArea) Text('Outside the checked pincode', style: TextStyle(fontSize: 12, color: palette.gold)),
                ],
              ),
            ),
            Icon(selected && inArea ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? palette.ink : palette.line),
          ],
        ),
      ),
    );
  }
}

class PickupStorePage extends StatelessWidget {
  const PickupStorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final checkout = context.watch<CheckoutBloc>().state;
    final preferred = context.watch<SessionBloc>().state.session?.preferredStore;
    final stores = context.watch<CatalogBloc>().state.stores.where((store) => store.clickAndCollect).toList()
      ..sort((a, b) => (b.code == preferred ? 1 : 0).compareTo(a.code == preferred ? 1 : 0));
    return Scaffold(
      appBar: AppBar(title: const Text('Pickup store')),
      body: ListView(
        children: [
          const CheckoutStepper(step: 1, secondLabel: 'Store'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Collect from', style: text.headlineMedium?.copyWith(fontSize: 24)),
                const SizedBox(height: 6),
                Text('Bring the order number. The store holds your bag at the counter.', style: text.bodyMedium),
                const SizedBox(height: 14),
                if (stores.isEmpty) const EmptyState(icon: Icons.store_mall_directory_outlined, title: 'No pickup stores yet', body: 'Stores with Click & Collect appear here from kapson.com.'),
                for (final store in stores)
                  KapsonCard(
                    key: Key('pickup-${store.code}'),
                    margin: const EdgeInsets.only(bottom: 10),
                    selected: checkout.pickupStore?.code == store.code,
                    onTap: () => context.read<CheckoutBloc>().add(CheckoutPickupChosen(store)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconDisc(icon: Icons.storefront_outlined, inverted: checkout.pickupStore?.code == store.code),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(child: Text(store.name, style: text.titleMedium)),
                                  if (store.code == preferred) const Padding(padding: EdgeInsets.only(left: 6), child: KapsonBadge(label: 'PREFERRED', gold: true)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text('${store.address}, ${store.city} ${store.pincode}', style: text.bodySmall),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.schedule, size: 14, color: palette.muted),
                                  const SizedBox(width: 4),
                                  Flexible(child: Text(store.hours, style: TextStyle(fontSize: 12, color: palette.muted))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(checkout.pickupStore?.code == store.code ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: checkout.pickupStore?.code == store.code ? palette.ink : palette.line),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: StickyActionBar(
        child: FilledButton(
          key: const Key('pickup-continue'),
          style: _bigButton(),
          onPressed: checkout.pickupStore == null ? null : () => _next(context, const ReviewPage()),
          child: const Text('Collect here'),
        ),
      ),
    );
  }
}

class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});

  void _onState(BuildContext context, CheckoutState previous, CheckoutState state) {
    final order = state.order;
    if (order != null && previous.order != order) {
      context.read<BagBloc>().add(BagOrderRecorded(order));
      final session = context.read<SessionBloc>();
      if (session.state.signedIn) session.add(const SessionOrdersRefreshed());
      final navigator = Navigator.of(context);
      navigator.popUntil((route) => route.isFirst);
      navigator.push(kapsonSlide(OrderConfirmedPage(order: order)));
      return;
    }
    if (state.attempt == previous.attempt && !(previous.busy && !state.busy)) return;
    if (state.needsAccount) {
      Navigator.of(context).push(kapsonSlide(const SignInPage(reason: 'Sign in with your kapson.com account to place this order.')));
      return;
    }
    final error = state.error;
    if (error == null) return;
    if (previous.busy && !state.busy) {
      Navigator.of(context).push(kapsonSlide(OrderFailedPage(message: error)));
    } else {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final bag = context.watch<BagBloc>().state;
    final pin = context.watch<PincodeBloc>().state.result;
    final account = context.watch<SessionBloc>().state;
    final remote = context.read<StoreApi>().remote;
    return BlocBuilder<CheckoutBloc, CheckoutState>(
      builder: (context, checkout) {
        final now = checkout.mode == FulfillmentMode.kapsonsNow;
        final shipping = estimatedShipping(checkout.mode, bag.total);
        return _ReviewListener(
            onState: (previous, state) => _onState(context, previous, state),
            child: Stack(
              children: [
                Scaffold(
                  appBar: AppBar(title: const Text('Review order')),
                  body: ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      CheckoutStepper(step: 2, secondLabel: now ? 'Address' : 'Store'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            KapsonCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      IconDisc(icon: now ? Icons.bolt : Icons.storefront_outlined, inverted: true),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(checkout.mode.label, style: text.titleMedium),
                                            Text(
                                              now ? 'From ${pin?.hub?.name ?? 'the hub'} · before ${pin?.hub?.cutoff ?? 'cutoff'}' : 'Held at the counter under your order number',
                                              style: text.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Change')),
                                    ],
                                  ),
                                  const Divider(height: 22),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(now ? Icons.home_outlined : Icons.place_outlined, color: palette.muted, size: 20),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          now
                                              ? (checkout.address == null ? 'No address chosen' : '${checkout.address!.label} · ${checkout.address!.summary}')
                                              : (checkout.pickupStore == null ? 'No store chosen' : '${checkout.pickupStore!.name}\n${checkout.pickupStore!.address}, ${checkout.pickupStore!.city}'),
                                          style: text.bodyMedium?.copyWith(color: palette.ink),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            KapsonCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${bag.count} pieces', style: text.titleMedium),
                                  const SizedBox(height: 10),
                                  for (final line in bag.lines)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Row(
                                        children: [
                                          ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 48, height: 64, child: ProductImage(item: line.item))),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(line.item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyMedium?.copyWith(color: palette.ink, fontWeight: FontWeight.w600)),
                                                Text('${line.item.brand} · Size ${line.size} · Qty ${line.qty}', style: text.bodySmall),
                                              ],
                                            ),
                                          ),
                                          Text(formatRupee(line.lineTotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            KapsonCard(
                              color: palette.stone,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                children: [
                                  AmountRow(label: 'Subtotal', value: formatRupee(bag.total)),
                                  AmountRow(label: now ? 'Delivery' : 'Pickup', value: shipping == 0 ? 'Free' : formatRupee(shipping)),
                                  const Divider(height: 20),
                                  AmountRow(label: 'Total', value: formatRupee(bag.total + shipping), strong: true),
                                  const SizedBox(height: 4),
                                  Text('The store confirms the final fee when it accepts the order.', style: text.bodySmall?.copyWith(color: palette.muted)),
                                ],
                              ),
                            ),
                            if (remote && !account.signedIn)
                              NavCard(
                                icon: Icons.lock_outline,
                                title: 'Sign in to place the order',
                                subtitle: 'Orders go to your kapson.com customer account.',
                                onTap: () => Navigator.of(context).push(kapsonSlide(const SignInPage())),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  bottomNavigationBar: StickyActionBar(
                    child: FilledButton(
                      key: const Key('place-order-confirm'),
                      style: _bigButton(),
                      onPressed: checkout.busy
                          ? null
                          : () => context.read<CheckoutBloc>().add(CheckoutSubmitted(signedIn: account.signedIn, pin: pin, lines: bag.lines)),
                      child: Text('Place order · ${formatRupee(bag.total + shipping)}'),
                    ),
                  ),
                ),
                if (checkout.busy) const _PlacingOverlay(),
              ],
            ),
        );
      },
    );
  }
}

/// Hands previous and next checkout states to the review page.
class _ReviewListener extends StatefulWidget {
  const _ReviewListener({required this.onState, required this.child});

  final void Function(CheckoutState previous, CheckoutState next) onState;
  final Widget child;

  @override
  State<_ReviewListener> createState() => _ReviewListenerState();
}

class _ReviewListenerState extends State<_ReviewListener> {
  late CheckoutState _last = context.read<CheckoutBloc>().state;

  @override
  Widget build(BuildContext context) => BlocListener<CheckoutBloc, CheckoutState>(
        listener: (context, state) {
          final previous = _last;
          _last = state;
          widget.onState(previous, state);
        },
        child: widget.child,
      );
}

class _PlacingOverlay extends StatelessWidget {
  const _PlacingOverlay();

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(40),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: palette.canvas, borderRadius: BorderRadius.circular(18)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: palette.ink),
                const SizedBox(height: 16),
                Text('Placing your order', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('Reserving hub stock for your sizes…', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OrderConfirmedPage extends StatelessWidget {
  const OrderConfirmedPage({super.key, required this.order});

  final ShopOrder order;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final pickup = order.fulfillment == 'StorePickup';
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, actions: [
        IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst)),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: const Duration(milliseconds: 520),
            curve: Curves.elasticOut,
            builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
            child: Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: palette.ink, shape: BoxShape.circle),
                child: Icon(Icons.check, color: palette.gold, size: 52),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Order confirmed', textAlign: TextAlign.center, style: text.headlineMedium),
          const SizedBox(height: 6),
          Text(order.number, textAlign: TextAlign.center, style: text.titleLarge?.copyWith(color: palette.gold, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          Text(
            pickup ? 'We are holding it at ${order.hub}. Show the pickup pass at the counter.' : '${order.hub} is packing it for ${order.pincode}. Arriving in about 30 minutes.',
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
          const SizedBox(height: 22),
          KapsonCard(
            color: palette.stone,
            child: Column(
              children: [
                AmountRow(label: 'Pieces', value: '${order.pieces}'),
                AmountRow(label: pickup ? 'Pickup at' : 'Packed at', value: order.hub),
                const Divider(height: 18),
                AmountRow(label: 'Order value', value: formatRupee(order.total), strong: true),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('track-order'),
            style: _bigButton(),
            onPressed: () => Navigator.of(context).pushReplacement(kapsonSlide(pickup ? PickupPassPage(order: order) : TrackingPage(order: order))),
            icon: Icon(pickup ? Icons.qr_code_2 : Icons.local_shipping_outlined),
            label: Text(pickup ? 'Show pickup pass' : 'Track delivery'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            key: const Key('continue-shopping'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
              ShellScope.go(context, KapsonTab.shop, popToRoot: true);
            },
            child: const Text('Continue shopping'),
          ),
        ],
      ),
    );
  }
}

class OrderFailedPage extends StatelessWidget {
  const OrderFailedPage({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order not placed')),
      body: ListView(
        children: [
          EmptyState(
            icon: Icons.error_outline,
            title: 'We could not place this order',
            body: '$message\n\nHub stock may have run out or the delivery window may have closed. Your bag is unchanged.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                FilledButton(key: const Key('retry-order'), style: _bigButton(), onPressed: () => Navigator.of(context).pop(), child: const Text('Back to review')),
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                  child: const Text('Back to bag'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
