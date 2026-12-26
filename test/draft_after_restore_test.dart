import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/app/app_module.dart';
import 'package:twelvestepsapp/evening_ritual/models/reflection_entry.dart';
import 'package:twelvestepsapp/gratitude/models/gratitude_entry.dart';
import 'package:twelvestepsapp/shared/models/app_entry.dart';
import 'package:twelvestepsapp/shared/services/app_switcher_service.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/sync_payload_builder.dart';
import 'package:twelvestepsapp/shared/utils/app_theme.dart';

import 'support/hive_test_harness.dart';
import 'support/tool_page.dart';

/// A page under another one is taken out for a moment and put back, and hands
/// its text over then. That copy must be gone once the text is dealt with.
void main() {
  setUpAll(initializeDateFormatting);
  setUp(openAllBoxes);
  tearDown(closeAllBoxes);

  const phones = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  /// The settings page may show a spinner, which never settles.
  Future<void> passTime(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Evening Ritual writes the slider's first value while it is drawn.
  Future<void> draw(WidgetTester tester, Future<void> Function() body) =>
      act(tester, () async {
        await body();
        for (var round = 0; round < 3; round++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pumpAndSettle();
        }
        await writesDone([Hive.box<ReflectionEntry>('reflections_box')]);
      });

  void check(
    String tool, {
    Future<void> Function(WidgetTester tester)? open,
    required Future<void> Function(WidgetTester tester) finish,
  }) => testWidgets('$tool: finished text does not come back', (tester) async {
    tester.view
      ..physicalSize = const Size(800, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => AppSwitcherService.setSelectedAppId(tool));
    await draw(
      tester,
      () => tester.pumpWidget(
        ModularApp(
          module: AppModule(),
          child: Builder(
            builder: (context) => MaterialApp.router(
              theme: appTheme(ThemeData().textTheme),
              routerConfig: Modular.routerConfig,
            ),
          ),
        ),
      ),
    );
    expect(AppSwitcherService.selectedAppNotifier.value, tool);
    await open?.call(tester);
    final typed = find.widgetWithText(TextField, 'Typed here');
    await tester.enterText(find.byType(TextField).first, 'Typed here');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Data management'));
    await passTime(tester);
    await tester.tap(find.byTooltip('Back'));
    await passTime(tester);
    expect(typed, findsOneWidget);

    await finish(tester);
    expect(typed, findsNothing);

    await draw(
      tester,
      () => BackupRestoreService.restoreFromPayload(
        SyncPayloadBuilder.buildPayload(),
        createSafetyBackup: false,
      ),
    );
    expect(find.byType(TabBar), findsOneWidget);
    expect(typed, findsNothing);
    await draw(tester, () => tester.pumpWidget(const SizedBox()));
  }, variant: phones);

  check(
    AvailableApps.gratitude,
    finish: (tester) async {
      await tester.enterText(find.byType(TextField).last, 'The call');
      await tester.pumpAndSettle();
      await press(tester, find.text('Add'));
      expect(Hive.box<GratitudeEntry>('gratitude_box').length, 1);
    },
  );

  check(
    AvailableApps.fourthStepInventory,
    finish: (tester) async {
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
    },
  );

  check(
    AvailableApps.eveningRitual,
    open: (tester) => act(tester, () async {
      tester
          .widget<DropdownButton<ReflectionType>>(
            find.byWidgetPredicate((w) => w is DropdownButton<ReflectionType>),
          )
          .onChanged!(ReflectionType.afraid);
    }),
    finish: (tester) => press(tester, find.byTooltip('Cancel')),
  );
}
