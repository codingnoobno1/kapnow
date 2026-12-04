import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/media/editorial_assets.dart';
import '../../shared/widgets/pin_card.dart';
import '../../shop/bloc/catalog_bloc.dart';
import '../../shop/bloc/pincode_bloc.dart';
import '../../theme/kapson_theme.dart';
import '../local/phone_vault_cubit.dart';
import '../shell/app_shell.dart';

void _enterShop(BuildContext context) {
  context.read<PhoneVaultCubit>().markOnboardingSeen();
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => const AppShell(),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic), child: child),
    ),
    (_) => false,
  );
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _pages = PageController();
  int _index = 0;

  static const _slides = [
    (EditorialAssets.houseHero, 'KAPSON · SINCE 1989', 'Door to global fashion', 'The kapson.com edit of partner houses and House of Kapson labels, on your phone.'),
    (EditorialAssets.deptMen, 'KAPSONS NOW', 'Delivered in 30 minutes', 'Elante and South Delhi hubs pack and ride your order until cutoff.'),
    (EditorialAssets.deptWomen, 'CLICK & COLLECT', 'Or collect at any store', 'Every other pincode picks up at a Kapson store, held under your order number.'),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final last = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) {
              final slide = _slides[index];
              final url = EditorialAssets.url(context, slide.$1);
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (url.startsWith('http'))
                    Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: palette.ink))
                  else
                    ColoredBox(color: palette.ink),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withValues(alpha: 0.9), Colors.black.withValues(alpha: 0.1)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 170,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(slide.$2, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: palette.gold)),
                        const SizedBox(height: 10),
                        Text(slide.$3, style: const TextStyle(color: Colors.white, fontFamily: 'Georgia', fontSize: 34, height: 1.1)),
                        const SizedBox(height: 12),
                        Text(slide.$4, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: TextButton(
                key: const Key('welcome-skip'),
                onPressed: () => _enterShop(context),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Skip'),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: const EdgeInsets.only(right: 6),
                            width: i == _index ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(color: i == _index ? palette.gold : Colors.white38, borderRadius: BorderRadius.circular(4)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('welcome-next'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => last
                          ? Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PincodeOnboardingPage()))
                          : _pages.nextPage(duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic),
                      child: Text(last ? 'Check my pincode' : 'Next'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PincodeOnboardingPage extends StatelessWidget {
  const PincodeOnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<CatalogBloc>().state;
    final pin = context.watch<PincodeBloc>().state.result;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('STEP 1 OF 1', style: text.labelSmall),
                const SizedBox(height: 6),
                Text('Where are you shopping from?', style: text.headlineMedium),
                const SizedBox(height: 8),
                Text('Your pincode decides 30-minute delivery or Click & Collect. Change it any time from the shop.', style: text.bodyMedium),
              ],
            ),
          ),
          PinCard(styleCount: shelf.items.length, storeCount: shelf.stores.length),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: FilledButton(
            key: const Key('onboarding-done'),
            style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => _enterShop(context),
            child: Text(pin == null ? 'Browse without a pincode' : 'Start shopping'),
          ),
        ),
      ),
    );
  }
}
