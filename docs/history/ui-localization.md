# History: texts, languages and screens

## Rules

#### Texts
- DO: read the help texts against the screens after a change. They once described columns, categories and labels the app did not have.
- DO: anchor a search for a short name at word boundaries. A loose one matched "an" and "away".
- DO: keep "Just for Today" in English in Danish texts. The catalogue's own Danish title is not shown.
- DO NOT: build a title from the system language. The person's choice in the app decides.

#### Dates
- DO: give every date the active language. `DateFormat` alone writes English in a Danish screen.

#### Screen edges
- DO: leave the three system bar colours null, see `docs/research/android-system-bars.md`.

#### Colours
- DO: use `Colors.orange.shade900` or `Colors.green.shade700` with white, and test with `test/support/contrast.dart`. White on plain orange is 2.2 to 1 and on plain green 2.8, below the 3 a button needs.

#### Components
- DO: look at the drawn pages after a change of look; the head of `test/readable_pages_test.dart` says how. A test finds a cut text, not an ugly one.
- DO NOT: use the pure red, green and orange of the library, or a colour with alpha, for text. They are too pale on a light page.
- DO NOT: give a card a see-through colour. Its own shadow shows through; `AppCard` lays the colour over the page's.
- DO: open a question inside `runAsync` in a test when the answer writes to a box. What follows `askToConfirm` runs on the clock the question was opened on, and on the test's clock the Hive write hangs.
- DO: take what is needed after an answer (messenger, texts, callbacks) before the question. The page or card can be gone by then.

#### Material library
- DO: import Material from `material_ui`. The copy inside Flutter is deprecated, and `flutter analyze` is red with it.
- DO NOT: use a package's own Material buttons without a test on Android. `table_calendar` still uses Flutter's copy, and its buttons fail under `material_ui`; `DayCalendar` draws them instead.
- DO: try a taller calendar on a phone on its side too. The month fitted 320×568 upright and ran over the edge at 667×375.
- DO: keep `appPageTransitions` while `flutter_modular` builds the home page with Flutter's copy. Without it the home page stands still on Android while a page opens over it.

## Done, newest first

2026-12-25 | shared-components | Empty pages, questions, headings, date badges, edit and delete buttons and the frame of every tool are one component each, and a test finds copies [ADR-0012] | -
2026-12-25 | shared-buttons | Every button with words and the round + are one component each; the main button is pale in every tool, and saving is called "Save" everywhere | -
2026-12-25 | readable-pages | Cards, fields, windows and messages are shared too; every page is checked for cut, pale and broken texts in both languages, on a small phone and with large text. All tabs looked at on an iPhone 17 in Danish | f54ea4e
2026-12-23 | clear-all-data | "Clear All Entries" is called "Clear All Data", because it clears every tool; the question says what stays | -
2026-12-23 | unused-texts | 56 texts that no screen shows are gone | -
2026-12-23 | settings-tab-keeps | General Settings keeps what was typed after a look at the other tab | -
2026-12-23 | language-after-restore | A restore shows the language of the backup at once; it came at the next start, as if the app changed by itself | -
2026-12-23 | import-warning-text | The question before an import or a restore says in both languages that every tool the file or backup covers is replaced | -
2026-12-23 | policy-in-app | Data Management links to the privacy policy on phones and desktop; without a browser the address is shown | -
2026-12-23 | start-over-contrast | "Start Over", "Complete", "Skip" and the two import buttons have colours that can be read | -
2026-12-23 | calendar-month-button | "Month" opens the month and picking a day closes it; both pages scroll below it on a small phone, and a phone on its side has only the week | -
2026-12-23 | count-of-one | Texts with a number put it after a label ("Entries: 1") | -
2026-12-23 | clear-all-contrast | The red buttons have white text | -
2026-12-23 | store names | The stores use "12 Steps App" in English and "12 Trins App" in Danish; the app itself keeps one name | -
2026-12-23 | flutter-deprecations | The app uses `material_ui` and `onReorderItem`, `google_fonts` is version 9, and both rituals share one calendar; `flutter analyze` is clean | -
2026-08-07 | one name | Every place shows "12 Steps App", and a test holds it | c907645, 289acfb, 0b8ea53
2026-08-07 | naming rule | No public text names the fellowship, its initials or its books, and a test holds it | c3d5b5a, 5333038
2026-08-07 | edge to edge | No deprecated system bar calls, and every screen keeps clear of the gesture bar | 458a2cb
2026-08-07 | dates | Dates, calendars and weekdays follow the chosen language; Danish no longer uses one word for two fields | 458a2cb
