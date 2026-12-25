import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/shared/utils/app_theme.dart';

import 'support/all_pages.dart';
import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

/// Draws every page in both languages, on a common and on a small phone, and
/// with large letters. Everything must fit, and every text must stand out from
/// what is behind it.
///
/// To look at the pages, run this file with `--update-goldens` and
/// `--dart-define=DRAW_TO=` a folder. `--dart-define=FONTS=` a folder with
/// Poppins draws them in the app's own font.
const _drawTo = String.fromEnvironment('DRAW_TO');
const _fonts = String.fromEnvironment('FONTS');

void main() {
  late Directory files;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting();
    await loadFonts(_fonts);
  });

  setUp(() async {
    files = await Directory.systemTemp.createTemp('readable_');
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

  for (final (name, language, size, scale) in [
    ('en', 'en', const Size(393, 852), 1.0),
    ('da', 'da', const Size(393, 852), 1.0),
    ('small', 'da', const Size(320, 640), 1.0),
    ('large', 'da', const Size(360, 740), 2.0),
  ]) {
    group(name, () {
      for (final shown in allPages) {
        testWidgets(shown.name, (tester) async {
          debugDisableShadows = false;
          tester.view
            ..physicalSize = size * 2
            ..devicePixelRatio = 2;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final handle = tester.ensureSemantics();

          if (!shown.isEmpty) await tester.runAsync(seedAllPages);
          await settle(
            tester,
            () => tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: Locale(language),
                supportedLocales: const [Locale('en'), Locale('da')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: appTheme(
                  ThemeData().textTheme.apply(fontFamily: 'Letters'),
                ),
                home: shown.page(),
              ),
            ),
          );
          await shown.then?.call(tester);

          if (_drawTo.isNotEmpty) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('$_drawTo/$name/${shown.name}.png'),
            );
          }
          expect(_faults(), isEmpty);
          await expectLater(
            tester,
            meetsGuideline(_TextStandsOut(_halfShown())),
          );
          handle.dispose();
          debugDisableShadows = true;
          await settle(tester, () => tester.pumpWidget(const SizedBox()));
        });
      }
    });
  }
}

/// Texts that are cut or have a word broken in two, and cards whose sides do not
/// line up with those of the others.
List<String> _faults() {
  final faults = <String>[];
  final isLetter = RegExp(r'[\p{L}\d]', unicode: true);
  for (final element in find.byType(RichText).evaluate()) {
    final drawn = element.renderObject! as RenderParagraph;
    final text = drawn.text.toPlainText();
    final isSeeded = seededTexts.any(text.startsWith);
    if (drawn.didExceedMaxLines && !isSeeded) faults.add('cut: $text');

    double? lineOf(int at) => drawn
        .getBoxesForSelection(
          TextSelection(baseOffset: at, extentOffset: at + 1),
        )
        .firstOrNull
        ?.top;
    for (var at = 1; at < text.length; at++) {
      final before = lineOf(at - 1), here = lineOf(at);
      if (before == null || here == null) break; // Behind the dots
      if (isLetter.hasMatch(text[at - 1]) &&
          isLetter.hasMatch(text[at]) &&
          (here - before).abs() > 2) {
        faults.add('a word in two: $text');
        break;
      }
    }
  }
  final sides = <(int, int)>{};
  for (final card in find.byType(Card).evaluate()) {
    if (card.findAncestorWidgetOfExactType<Dialog>() != null) continue;
    // The card without its margin
    final frame = find
        .descendant(
          of: find.byElementPredicate((e) => e == card),
          matching: find.byType(Material),
        )
        .evaluate()
        .first;
    final box = frame.renderObject! as RenderBox;
    final left = box.localToGlobal(Offset.zero).dx;
    sides.add((left.round(), (left + box.size.width).round()));
  }
  if (sides.length > 1) faults.add('cards that do not line up: $sides');
  return faults;
}

/// The texts that a list has scrolled partly out of sight.
Set<String> _halfShown() {
  Rect place(RenderBox box) => box.localToGlobal(Offset.zero) & box.size;
  final texts = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    final list = Scrollable.maybeOf(element)?.context.findRenderObject();
    if (list is! RenderBox) continue;
    final text = element.renderObject! as RenderParagraph;
    final seen = place(text).intersect(place(list));
    if (seen.height < text.size.height - 0.5) {
      texts.add(text.text.toPlainText());
    }
  }
  return texts;
}

/// The contrast that the web's accessibility rules ask for. A number or a colon
/// alone has too few pixels to be measured, and so has the edge of a text that
/// is [halfShown].
class _TextStandsOut extends MinimumTextContrastGuideline {
  const _TextStandsOut(this.halfShown);

  final Set<String> halfShown;

  @override
  bool shouldSkipNode(SemanticsData data) =>
      super.shouldSkipNode(data) ||
      data.label.trim().length == 1 ||
      halfShown.contains(data.label);
}
