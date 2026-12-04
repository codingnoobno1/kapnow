import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/kapson_route.dart';
import '../../../core/routing/kapson_nav.dart';
import '../../../core/routing/kapson_screen_id.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../local/phone_vault_cubit.dart';
import '../../stores/presentation/stores_page.dart';
import 'orders_page.dart';
import 'saved_addresses_page.dart';
import 'sign_in_page.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SessionBloc>().state;
    final vault = context.watch<PhoneVaultCubit>().state;
    final session = account.session;
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final stores = context.watch<CatalogBloc>().state.stores;
    final preferredName = stores.where((store) => store.code == session?.preferredStore).map((store) => store.name).firstOrNull;
    void push(Widget page) => Navigator.of(context).push(kapsonSlide(page));

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: Navigator.of(context).canPop(), title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: palette.ink, borderRadius: kapsonCardRadius),
            child: session == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('KAPSON.COM ACCOUNT', style: text.labelSmall?.copyWith(color: palette.gold)),
                      const SizedBox(height: 6),
                      Text('Sign in for orders and a preferred store', style: text.titleLarge?.copyWith(color: palette.onInk)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              key: const Key('account-signin'),
                              style: FilledButton.styleFrom(backgroundColor: palette.gold, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                              onPressed: () => push(const SignInPage()),
                              child: const Text('Sign in'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('account-register'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.onInk,
                                side: BorderSide(color: palette.onInk.withValues(alpha: 0.5)),
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => push(const RegisterPage()),
                              child: const Text('Create account'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: palette.gold,
                        child: Text(session.name.isEmpty ? 'K' : session.name.characters.first.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(session.name, style: text.titleLarge?.copyWith(color: palette.onInk)),
                            Text(session.email, style: text.bodySmall?.copyWith(color: palette.onInk.withValues(alpha: 0.8))),
                            if (preferredName != null) Text('Preferred · $preferredName', style: text.bodySmall?.copyWith(color: palette.gold)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Stat(value: '${account.orders.length}', label: 'Orders', onTap: () => push(const OrdersPage()))),
              const SizedBox(width: 10),
              Expanded(child: _Stat(value: '${vault.wishlistSkus.length}', label: 'Wishlist', onTap: () => openKapsonScreen(context, KapsonScreenId.wishlist))),
              const SizedBox(width: 10),
              Expanded(child: _Stat(value: '${vault.addresses.length}', label: 'Addresses', onTap: () => push(const SavedAddressesPage()))),
            ],
          ),
          const SizedBox(height: 18),
          Text('Shopping', style: text.titleMedium),
          const SizedBox(height: 8),
          NavCard(key: const Key('account-orders'), icon: Icons.receipt_long_outlined, title: 'Orders', subtitle: 'Track delivery and pickup passes', onTap: () => push(const OrdersPage())),
          NavCard(icon: Icons.favorite_border, title: 'Wishlist', subtitle: '${vault.wishlistSkus.length} saved on this phone', onTap: () => openKapsonScreen(context, KapsonScreenId.wishlist)),
          NavCard(icon: Icons.history, title: 'Recently viewed', subtitle: '${vault.recentSkus.length} styles', onTap: () => openKapsonScreen(context, KapsonScreenId.recentlyViewed)),
          const SizedBox(height: 10),
          Text('Delivery', style: text.titleMedium),
          const SizedBox(height: 8),
          NavCard(icon: Icons.home_outlined, title: 'Saved addresses', subtitle: 'Kept on this phone', onTap: () => push(const SavedAddressesPage())),
          NavCard(
            icon: Icons.star_border,
            title: 'Preferred store',
            subtitle: preferredName ?? 'Choose a store for Click & Collect',
            onTap: () => push(const StoresPage(pickPreferred: true)),
          ),
          NavCard(icon: Icons.notifications_none, title: 'Notifications', subtitle: 'Order updates, delivery ETA, offers', onTap: () => openKapsonScreen(context, KapsonScreenId.notificationSettings)),
          const SizedBox(height: 10),
          Text('KAPSON', style: text.titleMedium),
          const SizedBox(height: 8),
          NavCard(icon: Icons.contrast, title: 'Appearance', subtitle: 'Atelier or night palette', onTap: () => openKapsonScreen(context, KapsonScreenId.appearance)),
          NavCard(icon: Icons.auto_stories_outlined, title: 'About KAPSON', subtitle: 'North India\'s fashion house since 1989', onTap: () => openKapsonScreen(context, KapsonScreenId.aboutKapson)),
          NavCard(icon: Icons.help_outline, title: 'Help & legal', onTap: () => openKapsonScreen(context, KapsonScreenId.helpLegal)),
          NavCard(icon: Icons.grid_view, title: 'All ${KapsonScreenId.values.length} screens', subtitle: 'Screen directory', onTap: () => openKapsonScreen(context, KapsonScreenId.screenRegistry)),
          if (session != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('account-signout'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () => context.read<SessionBloc>().add(const SessionSignedOut()),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.onTap});

  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => KapsonCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}
