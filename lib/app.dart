import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/store_api.dart';
import 'features/local/phone_vault_cubit.dart';
import 'features/shell/app_shell.dart';
import 'shop/bloc/bag_bloc.dart';
import 'shop/bloc/catalog_bloc.dart';
import 'shop/bloc/pincode_bloc.dart';
import 'shop/bloc/session_bloc.dart';
import 'splash/splash_page.dart';
import 'theme/kapson_theme.dart';

class KapsonNowApp extends StatelessWidget {
  const KapsonNowApp({super.key, this.clock, this.showSplash = true, this.store});

  final DateTime Function()? clock;
  final bool showSplash;
  final StoreApi? store;

  @override
  Widget build(BuildContext context) => RepositoryProvider<StoreApi>(
        create: (_) => store ?? MemoryStoreApi(),
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ThemeBloc()),
            BlocProvider(create: (context) => CatalogBloc(context.read<StoreApi>())),
            BlocProvider(create: (context) => PincodeBloc(context.read<StoreApi>())),
            BlocProvider(create: (context) => SessionBloc(context.read<StoreApi>())),
            BlocProvider(create: (_) => BagBloc(clock: clock)),
            BlocProvider(create: (_) => PhoneVaultCubit()),
          ],
          child: BlocBuilder<ThemeBloc, ThemeChoice>(
            builder: (context, choice) => MaterialApp(
              title: 'KAPSONS NOW',
              debugShowCheckedModeBanner: false,
              theme: KapsonTheme.of(choice.palette),
              home: showSplash ? const SplashPage() : const AppShell(),
            ),
          ),
        ),
      );
}
