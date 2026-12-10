import 'package:culture_route/features/events/presentation/widgets.dart';
import 'package:culture_route/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('finds an accessible event and opens an organizer draft', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();
    final captions = find.byKey(const Key('captions-filter'));
    if (!tester.widget<FilterChip>(captions).selected) {
      await tester.tap(captions);
      await tester.pumpAndSettle();
    }
    expect(find.text('Blue Clay Studio'), findsNothing);
    await _tapVisible(tester, find.byKey(const Key('save-courtyard-cinema')));
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Courtyard Cinema'));
    expect(find.text('Event details'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editor'));
    await tester.pumpAndSettle();
    const editorToken = String.fromEnvironment('CULTURE_TEST_EDITOR_TOKEN');
    final signIn = find.byKey(const Key('open-editor'));
    if (signIn.evaluate().isNotEmpty) {
      if (editorToken.isNotEmpty) {
        await tester.enterText(
          find.byKey(const Key('editor-token')),
          editorToken,
        );
      }
      await _tapVisible(tester, signIn);
    }
    await _tapVisible(tester, find.byKey(const Key('draft-gallery-preview')));
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Gallery Preview').last, findsOneWidget);
    if (editorToken.isEmpty) {
      await _tapVisible(tester, find.byKey(const Key('confirm-publish')));
      expect(
        find.text('There are no drafts available to publish.'),
        findsOneWidget,
      );
    }
  });
}

Future<void> _tapVisible(WidgetTester tester, Finder target) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final page = find
      .descendant(
        of: find.byType(PageBody).last,
        matching: find.byType(Scrollable),
      )
      .first;
  final visible = target.hitTestable();
  for (var attempt = 0; attempt < 15 && visible.evaluate().isEmpty; attempt++) {
    await tester.drag(page, const Offset(0, -100));
    await tester.pumpAndSettle();
  }
  expect(visible, findsOneWidget);
  await tester.tap(visible);
  await tester.pumpAndSettle();
}
