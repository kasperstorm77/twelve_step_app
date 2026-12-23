import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/shared/localizations.dart';

/// A text with a number has to read right for none, one and many. The number
/// therefore follows a label ("Entries: 1"), and no word depends on it.
void main() {
  const texts = <String, (String, Map<String, String>)>{
    'cannot_delete_i_am_in_use': (
      '%count%',
      {
        'en':
            'Cannot delete "%name%" because it is still used. Entries: #.\n\n'
            'Please remove or change the I Am where it is used first.',
        'da':
            'Kan ikke slette "%name%", fordi den stadig bruges. '
            'Indtastninger: #.\n\nFjern eller ændr først "Jeg er" dér, hvor den bruges.',
      },
    ),
    'import_skipped_records': (
      '%count%',
      {
        'en': 'Records that could not be read and were skipped: #',
        'da': 'Poster, der ikke kunne læses og blev sprunget over: #',
      },
    ),
    'confirm_delete_day': (
      '{count}',
      {
        'en': 'Delete everything from {date}? Reflections: #.',
        'da': 'Slet alt fra {date}? Refleksioner: #.',
      },
    ),
    'gratitude_entries_count': (
      '%d',
      {'en': 'Entries: #', 'da': 'Indtastninger: #'},
    ),
  };

  for (final MapEntry(key: key, value: (place, expected)) in texts.entries) {
    for (final language in ['en', 'da']) {
      testWidgets('$key, $language: 0, 1 and 2', (tester) async {
        late String text;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('da')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Builder(
              builder: (context) {
                text = t(context, key);
                return const SizedBox();
              },
            ),
          ),
        );
        for (final count in ['0', '1', '2']) {
          expect(
            text.replaceFirst(place, count),
            expected[language]!.replaceFirst('#', count),
          );
        }
      });
    }
  }
}
