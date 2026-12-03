import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_states.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/screens/courier_shell.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/theme/presentation/cubit/locale_cubit.dart';
import 'features/theme/presentation/cubit/theme_cubit.dart';
import 'l10n/app_localizations.dart';

/// Root widget. Arabic (RTL) is the default locale, matching the
/// product design; English is available as a secondary locale.
/// The theme is the single brand theme from `core/theme`; the theme
/// feature only switches its mode (system / light / dark).
///
/// The auth gate: session restore runs first (loading), then either
/// the courier shell (authenticated) or the login screen.
class YdanBiadApp extends StatelessWidget {
  const YdanBiadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ThemeCubit>()..load()),
        BlocProvider(create: (_) => sl<LocaleCubit>()..load()),
        BlocProvider(create: (_) => sl<AuthCubit>()..appStarted()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return MaterialApp(
                title: AppConfig.appName,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                locale: locale,
                supportedLocales: LocaleCubit.supported,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                home: BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, state) => switch (state) {
                    AuthUnknown() => const Scaffold(body: AppLoading()),
                    AuthAuthenticated() => const CourierShell(),
                    AuthUnauthenticated() => const LoginScreen(),
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
