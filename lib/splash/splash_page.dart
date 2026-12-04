import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/local/phone_vault_cubit.dart';
import '../features/onboarding/welcome_page.dart';
import '../features/shell/app_shell.dart';

/// Launch frame. The stone splash holds, then fades into the welcome on first
/// run or straight into the shop after that.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), _open);
  }

  void _open() {
    if (!mounted) return;
    final seen = context.read<PhoneVaultCubit>().state.seenOnboarding;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => seen ? const AppShell() : const WelcomePage(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('splash'),
      backgroundColor: const Color(0xFFF8F7F4),
      body: SizedBox.expand(
        child: Image.asset(
          'assets/brand/splash.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
