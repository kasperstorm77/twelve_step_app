import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/shared/pages/data_management_tab.dart';

import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

const _address = 'https://storm-ish.dk/twelve-steps/privacy.html';

/// Google Play asks for the privacy policy inside the app too.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');

  final opened = <String>[];
  late Object? Function() answer;
  late Directory files;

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
    files = await Directory.systemTemp.createTemp('privacy_link_');
    PathProviderPlatform.instance = TemporaryPaths(files.path);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(launcher, null);
    await closeAllBoxes();
    await files.delete(recursive: true);
  });

  Future<void> tapLink(WidgetTester tester, String locale) async {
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
          home: const Scaffold(body: DataManagementTab()),
        ),
      ),
    );
    await settle();
    final label = locale == 'da' ? 'Privatlivspolitik' : 'Privacy policy';
    await tester.runAsync(() => tester.tap(find.text(label)));
    await settle();
  }

  for (final locale in ['en', 'da']) {
    testWidgets('$locale: the link opens the policy', (tester) async {
      await tapLink(tester, locale);
      expect(opened, [_address]);
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  final failures = <String, Object? Function()>{
    'says no': () => false,
    'throws': () => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
  };
  for (final MapEntry(key: name, value: failure) in failures.entries) {
    testWidgets('a device that $name is given the address', (tester) async {
      answer = failure;
      await tapLink(tester, 'en');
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
