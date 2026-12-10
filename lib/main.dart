import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'core/preferences.dart';
import 'core/services.dart';
import 'features/events/presentation/editor_pages.dart';
import 'features/events/presentation/pages.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  final prefs = SharedPreferencesAsync();
  final appearance = await loadAppearance(prefs);
  AppConfig? config;
  try {
    config = AppConfig.fromEnvironment();
  } on FormatException {
    // Surface a localized configuration error without making network requests.
  }
  runApp(
    ProviderScope(
      overrides: [
        if (config != null) configProvider.overrideWithValue(config),
        initialAppearanceProvider.overrideWithValue(appearance),
        preferencesStoreProvider.overrideWithValue(prefs.setString),
      ],
      child: CultureRouteApp(invalidConfig: config == null),
    ),
  );
}

class CultureRouteApp extends ConsumerStatefulWidget {
  const CultureRouteApp({super.key, this.invalidConfig = false});
  final bool invalidConfig;
  @override
  ConsumerState<CultureRouteApp> createState() => _CultureRouteAppState();
}

class _CultureRouteAppState extends ConsumerState<CultureRouteApp> {
  late final _router = GoRouter(
    redirect: (context, state) =>
        widget.invalidConfig && state.uri.path != '/' ? '/' : null,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => widget.invalidConfig
            ? Scaffold(
                body: Center(
                  child: Text(AppLocalizations.of(context)!.configError),
                ),
              )
            : const CultureShell(0),
      ),
      GoRoute(
        path: '/saved',
        builder: (context, state) => const CultureShell(1),
      ),
      GoRoute(
        path: '/event/:id',
        builder: (context, state) => DetailPage(state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(path: '/editor', builder: (context, state) => const EditorPage()),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appearanceProvider);
    return MaterialApp.router(
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.app,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(prefs.language),
      themeMode: prefs.theme,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
    );
  }
}

ThemeData _theme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff81432e),
    brightness: brightness,
    surface: light ? const Color(0xfffcf8ee) : const Color(0xff211b16),
    secondaryContainer: light
        ? const Color(0xffeadfca)
        : const Color(0xff483b2e),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    cardTheme: CardThemeData(
      color: light ? const Color(0xfff2ead8) : const Color(0xff2e261e),
    ),
  );
}
