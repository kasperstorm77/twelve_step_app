import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/shared/widgets/app_dialogs.dart';
import 'package:twelvestepsapp/shared/widgets/empty_state.dart';
import 'package:twelvestepsapp/shared/widgets/reading_text.dart';

/// The components every screen shares, and the rule that nothing is built a
/// second time beside them.
void main() {
  group('one component per kind', () {
    /// What gives a copy away, and the one file it belongs in.
    final owners = {
      RegExp(r'showDialog<bool>\('): 'app_dialogs.dart',
      RegExp(r'\bappBarActions\('): 'tool_page.dart',
      RegExp(r'Icons\.(edit|delete|delete_outline|drag_handle)\b'):
          'row_buttons.dart',
      RegExp(r'\bformatMonthAbbrev\('): 'badges.dart',
      RegExp(r"'show_(more|less)'"): 'show_more_link.dart',
      RegExp(r'\bsize: 64\b'): 'empty_state.dart',
      RegExp(r'[pP]rimary,\s*fontWeight: FontWeight\.w600'):
          'labelled_text.dart',
      RegExp(r'\bText\(\s*_(displayTextFor|historyReadingText)\('):
          'reading_text.dart',
      RegExp(r'\bAlertDialog\('): 'app_dialogs.dart',
      RegExp(r'\bSnackBar\('): 'notice.dart',
      RegExp(r'\bTabBar\('): 'tool_page.dart',
      RegExp(r'\bCard\('): 'app_card.dart',
      RegExp(
        r'\b(TextField|TextFormField|OutlineInputBorder|SwitchListTile)\(|'
        r'\bDropdownButton',
      ): 'app_fields.dart',
      RegExp(
        r'\b((Elevated|Filled|Outlined|Text|FloatingAction)Button(\.\w+)?\(|'
        r'IconButton\.(filled|outlined)\w*\(|'
        r'backgroundColor: \w+,\s*foregroundColor:)',
      ): 'app_buttons.dart',
      RegExp(r'Icons\.lock\b'): 'day_header.dart',
      // Too pale to read on a light page; see goodColor, warnColor and badColor
      RegExp(r'\bColors\.(red|green|orange|grey)\b'): 'app_theme.dart',
    };

    /// Where the function or the text itself is defined.
    const definitions = {
      'app_bar_actions.dart',
      'date_formats.dart',
      'localizations.dart',
    };

    test('no screen builds its own', () {
      final copies = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            for (final MapEntry(key: sign, value: owner) in owners.entries)
              if (!file.path.endsWith('/$owner') &&
                  !definitions.contains(file.uri.pathSegments.last) &&
                  sign.hasMatch(file.readAsStringSync()))
                '${file.path} builds what lib/shared/widgets/$owner is for',
      ];
      expect(copies, isEmpty);
    });

    test('every sign is one its component has', () {
      for (final MapEntry(key: sign, value: owner) in owners.entries) {
        // Named after its callers, and named in order not to be used at all
        if (const {'reading_text.dart', 'app_theme.dart'}.contains(owner)) {
          continue;
        }
        final text = File('lib/shared/widgets/$owner').readAsStringSync();
        expect(sign.hasMatch(text), isTrue, reason: '$sign in $owner');
      }
    });
  });

  group('a text to read', () {
    for (final (name, stored, shown) in [
      (
        'a pasted column flows',
        'one two\nthree four\nfive',
        'one two three four five',
      ),
      ('Danish letters too', 'en to\nær\nøl\nål', 'en to ær øl ål'),
      (
        'a capital in the middle',
        'when\nI go\nto the\nsea',
        'when I go to the sea',
      ),
      (
        'the last word stands alone',
        'we go\nto the\nsea.\nAmen',
        'we go to the sea.\nAmen',
      ),
      (
        'a verse keeps its lines',
        'One line\nTwo lines\nThree',
        'One line\nTwo lines\nThree',
      ),
      (
        'a list keeps its lines',
        '- one\n- two\n1. three',
        '- one\n- two\n1. three',
      ),
      (
        'a list with letters too',
        'a) one\nb) two\nc) three',
        'a) one\nb) two\nc) three',
      ),
      ('a list after a colon', 'For:\nmy home', 'For:\nmy home'),
      (
        'paragraphs stay apart',
        'one\ntwo\n\n\nThree\nfour\n',
        'one two\n\nThree four',
      ),
      ('Windows line ends', 'one\r\ntwo\r\n\r\nThree', 'one two\n\nThree'),
      ('one line is as it was', 'One line.', 'One line.'),
      ('nothing', ' \n ', ''),
    ]) {
      test(name, () => expect(joinWrappedLines(stored), shown));
    }

    testWidgets('starts at the left, over the full width', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [ReadingText('Short'), ReadingText.note('n')],
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(ReadingText).first).width, 800);
      expect(tester.getTopLeft(find.text('Short')).dx, 16);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.textAlign, TextAlign.start);
      }
    });
  });

  testWidgets('an empty page fits where there is little height', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            height: 90,
            child: EmptyState(icon: Icons.list, text: 'Nothing', hint: 'Add'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  group('a question', () {
    Future<List<bool?>> ask(
      WidgetTester tester, {
      bool mustAnswer = false,
    }) async {
      final answers = <bool?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => answers.add(
                await askToConfirm(
                  context,
                  title: 'Sure?',
                  content: const Text('It is gone then.'),
                  action: 'Go',
                  mustAnswer: mustAnswer,
                ),
              ),
              child: const Text('ask'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
      return answers;
    }

    for (final (button, answer) in [('Go', true), ('Cancel', false)]) {
      testWidgets('"$button" answers $answer', (tester) async {
        final answers = await ask(tester);
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        expect(answers, [answer]);
      });
    }

    testWidgets('closed without an answer is no answer', (tester) async {
      final answers = await ask(tester);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(answers, [null]);
    });

    testWidgets('that must be answered stays', (tester) async {
      final answers = await ask(tester, mustAnswer: true);
      await tester.tapAt(Offset.zero);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Sure?'), findsOneWidget);
      expect(answers, isEmpty);
    });
  });
}
