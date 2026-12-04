import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/store_api.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/pin_card.dart';
import '../../../shop/bloc/pincode_bloc.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../account/presentation/sign_in_page.dart';
import '../../../core/navigation/kapson_route.dart';

class StoreDetailPage extends StatelessWidget {
  const StoreDetailPage({super.key, required this.store});

  final StoreStop store;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final account = context.watch<SessionBloc>().state;
    final preferred = account.session?.preferredStore == store.code;
    final pin = context.watch<PincodeBloc>().state.result;
    final checkedHere = pin != null && pin.pincode == store.pincode;
    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (previous, next) => next.message != null && previous.message != next.message,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(state.message!))),
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 200,
              backgroundColor: palette.ink,
              foregroundColor: palette.onInk,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsetsDirectional.only(start: 56, bottom: 14, end: 16),
                title: Text(store.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: palette.onInk, fontFamily: 'Georgia', fontSize: 17)),
                background: DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [palette.ink, palette.inkSoft], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: Align(
                    alignment: const Alignment(0.8, -0.1),
                    child: Icon(store.isHub ? Icons.bolt : Icons.storefront, size: 90, color: palette.gold.withValues(alpha: 0.35)),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              sliver: SliverList.list(
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      KapsonBadge(label: store.city.toUpperCase(), light: true),
                      if (store.isHub) const KapsonBadge(label: '30-MIN HUB'),
                      if (store.clickAndCollect) const KapsonBadge(label: 'CLICK & COLLECT', gold: true),
                      if (preferred) const KapsonBadge(label: 'PREFERRED', gold: true),
                    ],
                  ),
                  const SizedBox(height: 14),
                  KapsonCard(
                    child: Column(
                      children: [
                        _InfoRow(icon: Icons.place_outlined, label: '${store.address}\n${store.city}, ${store.state} ${store.pincode}'),
                        const Divider(height: 20),
                        _InfoRow(icon: Icons.schedule, label: store.hours),
                        const Divider(height: 20),
                        _InfoRow(icon: Icons.call_outlined, label: store.phone),
                        const Divider(height: 20),
                        _InfoRow(icon: Icons.tag, label: store.code),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (checkedHere) ...[PinStatusBanner(pin: pin), const SizedBox(height: 14)],
                  NavCard(
                    key: const Key('store-check-pin'),
                    icon: Icons.pin_drop_outlined,
                    title: 'Check delivery to ${store.pincode}',
                    subtitle: store.isHub ? 'See whether 30-minute delivery is open now' : 'See which hub serves this area',
                    onTap: () => context.read<PincodeBloc>().add(PincodeSubmitted(store.pincode)),
                  ),
                  NavCard(
                    key: const Key('store-preferred'),
                    icon: preferred ? Icons.star : Icons.star_border,
                    title: preferred ? 'Your preferred store' : 'Set as preferred store',
                    subtitle: account.signedIn ? 'Saved to your kapson.com account' : 'Sign in to save it to your account',
                    trailing: account.busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
                    onTap: preferred || account.busy
                        ? null
                        : () {
                            if (!account.signedIn) {
                              Navigator.of(context).push(kapsonSlide(const SignInPage(reason: 'Sign in to save a preferred store.')));
                              return;
                            }
                            context.read<SessionBloc>().add(SessionPreferredStoreChanged(store.code));
                          },
                  ),
                  if (store.clickAndCollect)
                    const NavCard(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Pick up here',
                      subtitle: 'Choose Click & Collect at checkout and select this store.',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: context.kapson.muted),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.kapson.ink))),
        ],
      );
}
