import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shop/bloc/bag_bloc.dart';
import '../../shop/bloc/pincode_bloc.dart';
import '../account/presentation/account_page.dart';
import '../bag/presentation/bag_page.dart';
import '../catalog/presentation/catalog_page.dart';
import '../local/phone_vault_cubit.dart';
import '../shop/presentation/shop_page.dart';
import '../stores/presentation/stores_page.dart';
import 'kapson_bottom_nav.dart';

/// Five persistent tabs. Each tab owns a navigator, so switching tabs keeps
/// the stack and scroll position, and Android back pops inside the tab first.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTab = KapsonTab.shop});

  final KapsonTab initialTab;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  late KapsonTab _tab = widget.initialTab;
  final _navigators = {for (final tab in KapsonTab.values) tab: GlobalKey<NavigatorState>()};
  late final Set<KapsonTab> _built = {widget.initialTab};

  KapsonTab get tab => _tab;

  void select(KapsonTab tab, {bool popToRoot = false}) {
    if (tab == _tab) {
      _navigators[tab]!.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _built.add(tab);
      _tab = tab;
    });
    if (popToRoot) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigators[tab]!.currentState?.popUntil((route) => route.isFirst));
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final last = context.read<PhoneVaultCubit>().state.lastPincode;
      final pins = context.read<PincodeBloc>();
      if (last != null && pins.state.result == null && !pins.state.checking) pins.add(PincodeSubmitted(last));
    });
  }

  Widget _root(KapsonTab tab) => switch (tab) {
        KapsonTab.shop => const ShopPage(),
        KapsonTab.catalog => const CatalogPage(isTabRoot: true),
        KapsonTab.stores => const StoresPage(),
        KapsonTab.bag => const BagPage(),
        KapsonTab.account => const AccountPage(),
      };

  Future<void> _back() async {
    final navigator = _navigators[_tab]!.currentState;
    if (navigator != null && await navigator.maybePop()) return;
    if (_tab != KapsonTab.shop) {
      select(KapsonTab.shop);
      return;
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final bagCount = context.select<BagBloc, int>((bag) => bag.state.count);
    return ShellScope(
      shell: this,
      child: BlocListener<PincodeBloc, PincodeState>(
        listenWhen: (previous, next) => next.result != null && previous.result != next.result,
        listener: (context, state) => context.read<PhoneVaultCubit>().rememberPincode(state.result!.pincode),
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            body: Stack(
              children: [
                for (final tab in KapsonTab.values)
                  if (_built.contains(tab))
                    Offstage(
                      offstage: tab != _tab,
                      child: TickerMode(
                        enabled: tab == _tab,
                        child: HeroControllerScope(
                          controller: MaterialApp.createMaterialHeroController(),
                          child: Navigator(
                            key: _navigators[tab],
                            onGenerateRoute: (settings) => MaterialPageRoute<void>(settings: settings, builder: (_) => _root(tab)),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
            bottomNavigationBar: KapsonBottomNav(current: _tab, bagCount: bagCount, onSelect: select),
          ),
        ),
      ),
    );
  }
}

class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.shell, required super.child});

  final AppShellState shell;

  static AppShellState? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<ShellScope>()?.shell;

  /// Switches tab when the shell is present; otherwise pushes [fallback] on the current navigator.
  static void go(BuildContext context, KapsonTab tab, {bool popToRoot = false, Widget? fallback}) {
    final shell = maybeOf(context);
    if (shell != null) {
      shell.select(tab, popToRoot: popToRoot);
    } else if (fallback != null) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => fallback));
    }
  }

  @override
  bool updateShouldNotify(ShellScope oldWidget) => false;
}
