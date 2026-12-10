import 'package:culture_route/core/preferences.dart';
import 'package:culture_route/core/services.dart';
import 'package:culture_route/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/store.dart';

Future<void> mount(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(455, 940));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cultureStoreProvider.overrideWithValue(MemoryCultureStore()),
        preferencesStoreProvider.overrideWithValue((key, value) async {}),
      ],
      child: const CultureRouteApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(tz.initializeTimeZones);

  testWidgets('filters by captions, shows venue details, and saves the event', (
    tester,
  ) async {
    await mount(tester);
    expect(find.text('Blue Clay Studio'), findsOneWidget);
    await tester.tap(find.byKey(const Key('captions-filter')));
    await tester.pumpAndSettle();
    expect(find.text('Blue Clay Studio'), findsNothing);
    expect(find.text('Courtyard Cinema'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-courtyard-cinema')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courtyard Cinema'));
    await tester.pumpAndSettle();
    expect(find.text('Karaköy, Istanbul'), findsOneWidget);
    expect(find.text('Street Screen Society'), findsOneWidget);
  });

  testWidgets('switches to dark and Turkish, then opens editor drafts', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Türkçe').last);
    await tester.pumpAndSettle();
    expect(find.text('Ayarlar'), findsOneWidget);
    await tester.tap(find.text('Editör'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-editor')));
    await tester.pumpAndSettle();
    expect(find.text('Galeri Ön Gösterimi'), findsOneWidget);
  });
}
