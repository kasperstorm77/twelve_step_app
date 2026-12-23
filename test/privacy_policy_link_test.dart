import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/pages/data_management_tab_mobile.dart'
    as phone;
import 'package:twelvestepsapp/shared/pages/data_management_tab_windows.dart'
    as desktop;

import 'support/hive_test_harness.dart';

const _address = 'https://storm-ish.dk/twelve-steps/privacy.html';

/// Google Play asks for the privacy policy inside the app too.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');

  final opened = <String>[];
  late Object? Function() answer;

  setUpAll(initializeDateFormatting);

  setUp(() async {
    opened.clear();
    answer = () => true;
    messenger.setMockMethodCallHandler(launcher, (call) async {
      if (call.method != 'launch') return null;
      final arguments = call.arguments as Map;
      expect(arguments['useWebView'], isFalse, reason: 'the browser opens it');
      opened.add(arguments['url'] as String);
      return answer();
    });
    await openAllBoxes();
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(launcher, null);
    await closeAllBoxes();
  });

  Future<void> tapLink(WidgetTester tester, Widget page, String locale) async {
    tester.view
      ..physicalSize = const Size(900, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await tester.runAsync(
      () => tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          supportedLocales: const [Locale('en'), Locale('da')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: page),
        ),
      ),
    );
    await settle();
    final label = locale == 'da' ? 'Privatlivspolitik' : 'Privacy policy';
    await tester.runAsync(() => tester.tap(find.text(label)));
    await settle();
  }

  Box<InventoryEntry> box() => Hive.box<InventoryEntry>('entries');
  final pages = <String, Widget Function()>{
    'phones': () => phone.DataManagementTab(box: box()),
    'desktop': () => desktop.DataManagementTab(box: box()),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    for (final locale in ['en', 'da']) {
      testWidgets('$name, $locale: the link opens the policy', (tester) async {
        await tapLink(tester, page(), locale);
        expect(opened, [_address]);
        expect(find.byType(SnackBar), findsNothing);
      });
    }
  }

  final failures = <String, Object? Function()>{
    'says no': () => false,
    'throws': () => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
  };
  for (final MapEntry(key: name, value: failure) in failures.entries) {
    testWidgets('a device that $name is given the address', (tester) async {
      answer = failure;
      await tapLink(tester, pages['phones']!(), 'en');
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining(_address),
        ),
        findsOneWidget,
      );
    });
  }
}
