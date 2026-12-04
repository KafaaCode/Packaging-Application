import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar'), Locale('nl'), Locale('fr'), Locale('de'), Locale('tr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const FripApp(),
      ),
    ),
  );
}

class FripApp extends ConsumerWidget {
  const FripApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabic = context.locale.languageCode == 'ar';
    // Every API call carries the current UI language.
    ref.read(apiClientProvider).locale = context.locale.languageCode;

    return MaterialApp.router(
      title: 'Frip Trading',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      themeMode: ref.watch(themeProvider),
      theme: AppTheme.build(dark: false, arabic: arabic),
      darkTheme: AppTheme.build(dark: true, arabic: arabic),
      // Directionality (RTL for Arabic) is derived from the locale by Flutter's localization delegates.
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}
