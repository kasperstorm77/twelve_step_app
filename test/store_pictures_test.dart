import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/agnosticism/pages/agnosticism_home.dart';
import 'package:twelvestepsapp/eighth_step/pages/eighth_step_home.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_home.dart';
import 'package:twelvestepsapp/fourth_step/pages/fourth_step_home.dart';
import 'package:twelvestepsapp/gratitude/pages/gratitude_home.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_home.dart';
import 'package:twelvestepsapp/notifications/pages/notifications_home.dart';

import 'support/all_pages.dart';
import 'support/demo_data.dart';
import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

/// The pictures of both stores, drawn by the app's own pages with invented
/// entries. No phone is needed, and nobody's own data can get into one.
///
/// `STORE_PICTURES=build/store_pictures flutter test test/store_pictures_test.dart`
/// writes them in the folders that the store scripts take. Only then does it
/// fetch the app's own font from Google, as the app does. Without the variable
/// it only checks that each page opens with its entries.
final _folder = Platform.environment['STORE_PICTURES'];

/// The sizes in pixels, and how many of them the device has to a point.
const _stores = [
  ('play', Size(1206, 2412), 3.0, {'en': 'en-GB', 'da': 'da-DK'}, true),
  (
    'app-store-iphone',
    Size(1290, 2796),
    3.0,
    {'en': 'en-GB', 'da': 'da'},
    false,
  ),
  ('app-store-ipad', Size(2752, 2064), 2.0, {'en': 'en-GB', 'da': 'da'}, false),
];

final _now = DateTime.now();

/// In the order of the store text, each with an entry that must be on it.
final _pages = <(String, Widget Function(), String, String)>[
  ('fourth_step', () => const ModularInventoryHome(), 'Money', 'Penge'),
  ('eighth_step', () => const EighthStepHome(), 'Mum', 'Mor'),
  (
    'morning_ritual',
    () => MorningRitualHome(now: () => _now),
    'Just for today, I will be happy.',
    'Kun for i dag vil jeg være glad.',
  ),
  (
    'evening_ritual',
    () => EveningRitualHome(now: () => _now),
    'At the meeting',
    'På mødet',
  ),
  (
    'gratitude',
    () => GratitudeHome(now: () => _now),
    'My sponsor',
    'Min sponsor',
  ),
  (
    'agnosticism',
    () => const AgnosticismHome(),
    'Needing to be right',
    'At skulle have ret',
  ),
  (
    'notifications',
    () => const NotificationsHome(),
    'Ring your sponsor',
    'Ring til din sponsor',
  ),
];

void main() {
  late Directory files;
  late TextTheme text;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting();
    await loadFonts('');
    text = ThemeData().textTheme.apply(fontFamily: 'Letters');
    if (_folder == null) return;
    // A test answers every call to the network with an error of its own.
    HttpOverrides.global = null;
    final fonts = await Directory.systemTemp.createTemp('fonts_');
    addTearDown(() => fonts.delete(recursive: true));
    PathProviderPlatform.instance = TemporaryPaths(fonts.path);
    text = GoogleFonts.poppinsTextTheme(ThemeData().textTheme);
    await GoogleFonts.pendingFonts();
  });

  setUp(() async {
    files = await Directory.systemTemp.createTemp('pictures_');
    PathProviderPlatform.instance = TemporaryPaths(files.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.'
          'WakelockPlusApi.toggle',
          (_) async =>
              const StandardMessageCodec().encodeMessage(<Object?>[null]),
        );
    await openAllBoxes();
  });

  tearDown(() async {
    await closeAllBoxes();
    await files.delete(recursive: true);
  });

  for (final (store, size, ratio, languages, isPlay) in _stores) {
    for (final MapEntry(key: language, value: locale) in languages.entries) {
      testWidgets('$store $locale', (tester) async {
        debugDisableShadows = false;
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = ratio;
        addTearDown(tester.view.reset);
        await tester.runAsync(() => seedDemoData(language, _now));

        for (final (index, (name, page, english, danish)) in _pages.indexed) {
          await settle(
            tester,
            () => tester.pumpWidget(
              KeyedSubtree(
                key: ValueKey(name),
                child: framed(page(), language, text),
              ),
            ),
          );
          if (name == 'fourth_step') await openTab(tester, 1);
          expect(
            find.textContaining(language == 'da' ? danish : english),
            findsWidgets,
            reason: name,
          );
          if (_folder != null) {
            await _save(
              tester,
              '$_folder/$store/$locale/${isPlay ? 'phoneScreenshots/' : ''}'
              '0${index + 1}_$name.png',
            );
          }
        }

        await settle(tester, () => tester.pumpWidget(const SizedBox()));
        debugDisableShadows = true;
        expect(Hive.box<dynamic>('settings').get('syncEnabled'), isNot(true));
      });
    }
  }
}

/// The whole screen as it is painted.
Future<void> _save(WidgetTester tester, String path) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final pixels = await image.toByteData();
    final picture = img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: pixels!.buffer,
      numChannels: 4,
    );
    image.dispose();
    final file = File(path);
    await file.parent.create(recursive: true);
    // The stores refuse a picture with transparency.
    await file.writeAsBytes(img.encodePng(picture.convert(numChannels: 3)));
  });
}
