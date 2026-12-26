import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/agnosticism/models/barrier_power_pair.dart';
import 'package:twelvestepsapp/agnosticism/pages/agnosticism_home.dart';
import 'package:twelvestepsapp/agnosticism/pages/pair_form_page.dart';
import 'package:twelvestepsapp/eighth_step/models/person.dart';
import 'package:twelvestepsapp/eighth_step/pages/eighth_step_home.dart';
import 'package:twelvestepsapp/evening_ritual/models/reflection_entry.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_home.dart';
import 'package:twelvestepsapp/fourth_step/models/i_am_definition.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/fourth_step/pages/fourth_step_home.dart';
import 'package:twelvestepsapp/gratitude/models/gratitude_entry.dart';
import 'package:twelvestepsapp/gratitude/pages/gratitude_home.dart';
import 'package:twelvestepsapp/morning_ritual/models/morning_ritual_entry.dart';
import 'package:twelvestepsapp/morning_ritual/models/ritual_item.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_home.dart';
import 'package:twelvestepsapp/notifications/models/app_notification.dart';
import 'package:twelvestepsapp/notifications/pages/notifications_home.dart';
import 'package:twelvestepsapp/shared/pages/data_management_page.dart';
import 'package:twelvestepsapp/shared/utils/app_theme.dart';

import 'hive_test_harness.dart';

/// A page as the person meets it: [page], after [then].
typedef Shown = ({
  String name,
  Widget Function() page,
  Future<void> Function(WidgetTester tester)? then,
  bool isEmpty,
});

final day = DateTime(2026, 12, 25, 7);

Shown _shown(
  String name,
  Widget Function() page, {
  Future<void> Function(WidgetTester)? then,
  bool isEmpty = false,
}) => (name: name, page: page, then: then, isEmpty: isEmpty);

/// Every page of the app, with something in it and with nothing.
final allPages = <Shown>[
  for (final isEmpty in [false, true]) ...[
    for (final (name, page, tabs) in <(String, Widget Function(), int)>[
      ('morning', () => MorningRitualHome(now: () => day), 3),
      ('evening', () => EveningRitualHome(now: () => day), 2),
      ('gratitude', () => GratitudeHome(now: () => day), 2),
      ('agnosticism', () => const AgnosticismHome(), 2),
      ('fourth', () => const ModularInventoryHome(), 3),
    ])
      for (var tab = 0; tab < tabs; tab++)
        _shown(
          '$name-${tab + 1}${isEmpty ? '-empty' : ''}',
          page,
          then: (tester) => openTab(tester, tab),
          isEmpty: isEmpty,
        ),
    _shown(
      'eighth${isEmpty ? '-empty' : ''}',
      () => const EighthStepHome(),
      isEmpty: isEmpty,
    ),
    _shown(
      'reminders${isEmpty ? '-empty' : ''}',
      () => const NotificationsHome(),
      isEmpty: isEmpty,
    ),
  ],
  _shown(
    'morning-prayer',
    () => MorningRitualHome(now: () => day),
    then: (tester) => _button(tester, Icons.play_arrow),
  ),
  _shown(
    'morning-timer',
    () => MorningRitualHome(now: () => day),
    then: (tester) async {
      await _button(tester, Icons.play_arrow);
      await _button(tester, Icons.check);
    },
  ),
  _shown('morning-done', () => MorningRitualHome(now: () => _doneDay)),
  _shown(
    'morning-item',
    () => MorningRitualHome(now: () => day),
    then: (tester) async {
      await openTab(tester, 2);
      await _button(tester, Icons.edit);
    },
  ),
  _shown(
    'morning-timer-item',
    () => MorningRitualHome(now: () => day),
    then: (tester) async {
      await openTab(tester, 2);
      await _button(tester, Icons.edit, at: 1);
    },
  ),
  _shown(
    'evening-delete',
    () => EveningRitualHome(now: () => day),
    then: (tester) async {
      await openTab(tester, 1);
      await _button(tester, Icons.delete);
    },
  ),
  _shown(
    'evening-edit',
    () => EveningRitualHome(now: () => day),
    then: (tester) => _button(tester, Icons.edit),
  ),
  _shown(
    'fourth-compact',
    () => const ModularInventoryHome(),
    then: (tester) async {
      await tester.runAsync(
        () => Hive.box<dynamic>(
          'settings',
        ).put('fourth_step_compact_view_enabled', true),
      );
      await openTab(tester, 1);
    },
  ),
  _shown(
    'fourth-edit',
    () => const ModularInventoryHome(),
    then: (tester) async {
      await openTab(tester, 1);
      await _button(tester, Icons.edit);
    },
  ),
  _shown(
    'eighth-person',
    () => const EighthStepHome(),
    then: (tester) => settle(
      tester,
      () async => tester.tap(find.byIcon(Icons.visibility).first),
    ),
  ),
  _shown(
    'agnosticism-pair',
    () => PairFormPage(
      box: Hive.box<BarrierPowerPair>('agnosticism_pairs'),
      editingPair: Hive.box<BarrierPowerPair>('agnosticism_pairs').get('one'),
    ),
  ),
  _shown(
    'reminder',
    () => const NotificationsHome(),
    then: (tester) => settle(
      tester,
      () async => tester.tap(find.textContaining(_long).first),
    ),
  ),
  _shown('settings', () => const DataManagementPage()),
  _shown(
    'settings-general',
    () => const DataManagementPage(),
    then: (tester) =>
        settle(tester, () async => tester.tap(find.byType(Tab).last)),
  ),
  _shown(
    'help',
    () => const ModularInventoryHome(),
    then: (tester) => settle(
      tester,
      () async => tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.help_outline),
        ),
      ),
    ),
  ),
  _shown(
    'switcher',
    () => const ModularInventoryHome(),
    then: (tester) => _button(tester, Icons.apps),
  ),
];

final _doneDay = DateTime(2026, 12, 24, 7);
const _long = 'A long walk by the harbour';

/// How the texts begin that a card may show in short.
const seededTexts = [_long, 'It was late'];

/// Runs [body] on the real clock, and waits for what it writes and draws.
Future<void> settle(WidgetTester tester, Future<void> Function() body) async {
  await tester.runAsync(() async {
    await body();
    for (var round = 0; round < 8; round++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await writesDone([
      Hive.box<RitualItem>('morning_ritual_items'),
      Hive.box<ReflectionEntry>('reflections_box'),
      Hive.box<dynamic>('settings'),
    ]);
  });
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> openTab(WidgetTester tester, int index) => settle(
  tester,
  () async => tester
      .widget<TabBar>(find.byType(TabBar))
      .controller!
      .animateTo(index, duration: Duration.zero),
);

Future<void> _button(WidgetTester tester, IconData icon, {int at = 0}) =>
    settle(tester, () async {
      final button = find
          .ancestor(
            of: find.byIcon(icon).at(at),
            matching: find.byWidgetPredicate(
              (w) => w is IconButton || w is ButtonStyleButton,
            ),
          )
          .first;
      final widget = tester.widget(button);
      (widget is IconButton
          ? widget.onPressed
          : (widget as ButtonStyleButton).onPressed)!();
    });

/// Something in every box, with texts that are long enough to need room.
Future<void> seedAllPages() async {
  final items = Hive.box<RitualItem>('morning_ritual_items');
  await items.put(
    'prayer',
    RitualItem(
      id: 'prayer',
      name: _long,
      type: RitualItemType.prayer,
      sortOrder: 0,
      prayerText:
          'The rain that falls on the\nroof tonight is the same\n'
          'rain that feeds the field.\n\nMay I hear it\nas it is.',
    ),
  );
  await items.put(
    'timer',
    RitualItem(
      id: 'timer',
      name: 'Silence',
      type: RitualItemType.timer,
      durationSeconds: 600,
      sortOrder: 1,
    ),
  );
  RitualItemRecord record(String id, RitualItemStatus status) =>
      RitualItemRecord(
        ritualItemId: id,
        ritualItemName: id == 'timer' ? 'Silence' : _long,
        status: status,
        originalDurationSeconds: id == 'timer' ? 600 : null,
      );
  final rituals = Hive.box<MorningRitualEntry>('morning_ritual_entries');
  for (final (index, statuses) in const [
    [RitualItemStatus.completed, RitualItemStatus.skipped],
    [RitualItemStatus.completed, RitualItemStatus.completed],
    [RitualItemStatus.skipped, RitualItemStatus.skipped],
  ].indexed) {
    await rituals.put(
      '$index',
      MorningRitualEntry(
        id: '$index',
        date: DateTime(2026, 12, 24 - index),
        items: [
          record('prayer', statuses.first),
          record('timer', statuses.last),
          record('prayer', statuses.last),
        ],
      ),
    );
  }

  final reflections = Hive.box<ReflectionEntry>('reflections_box');
  for (final date in [day, _doneDay]) {
    for (final entry in [
      for (final type in [ReflectionType.resentful, ReflectionType.afraid])
        ReflectionEntry(date: date, type: type, detail: '$_long, and home'),
      ReflectionEntry(
        date: date,
        type: ReflectionType.godsForgiveness,
        thinkingFocus: 7,
      ),
    ]) {
      await reflections.put(entry.internalId, entry);
    }
  }

  final gratitude = Hive.box<GratitudeEntry>('gratitude_box');
  for (final date in [_doneDay, day]) {
    await gratitude.add(
      GratitudeEntry(
        date: date,
        gratitudeTowards: _long,
        gratefulFor: 'The light, and the company on the way back',
        createdAt: date,
      ),
    );
  }

  final pairs = Hive.box<BarrierPowerPair>('agnosticism_pairs');
  for (final id in ['one', 'two', 'archived']) {
    await pairs.put(
      id,
      BarrierPowerPair(
        id: id,
        barrier: 'I decide alone',
        connectedFear: 'Being left on my own with it',
        power: _long,
        createdAt: _doneDay,
        isArchived: id == 'archived',
        archivedAt: id == 'archived' ? _doneDay : null,
      ),
    );
  }

  await Hive.box<IAmDefinition>(
    'i_am_definitions',
  ).add(IAmDefinition(id: 'me', name: 'A friend', reasonToExist: 'To listen'));
  final entries = Hive.box<InventoryEntry>('entries');
  for (final (order, category) in InventoryCategory.values.indexed) {
    await entries.add(
      InventoryEntry(
        _long,
        'It was late, and nobody said so',
        'Pride and security',
        'I did not ask',
        'Impatience',
        iAmIds: ['me'],
        category: category,
        id: 'entry$order',
        order: order,
      ),
    );
  }

  final people = Hive.box<Person>('people_box');
  for (final (index, column) in ColumnType.values.indexed) {
    final person = Person(
      internalId: 'person$index',
      name: 'Alexandra $index',
      amends: 'A letter',
      column: column,
      amendsDone: index == 0,
      sortOrder: index,
    );
    await people.put(person.internalId, person);
  }

  final reminders = Hive.box<AppNotification>('notifications_box');
  for (final type in NotificationScheduleType.values) {
    await reminders.put(
      type.name,
      AppNotification(
        id: type.name,
        notificationId: type.index * 8,
        title: _long,
        body: 'Before breakfast',
        enabled: type == NotificationScheduleType.daily,
        scheduleType: type,
        timeMinutes: 450,
        weekdays: const [1, 2, 3, 4, 5, 6],
        createdAt: day,
        lastModified: day,
      ),
    );
  }
}

/// [page] in the frame that the app gives it, with the letters of [text].
Widget framed(Widget page, String language, TextTheme text) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: Locale(language),
  supportedLocales: const [Locale('en'), Locale('da')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: appTheme(text),
  home: page,
);

/// Real letters. The test font draws a square for each, which no page fits.
/// The app's own font comes from the network, so [folder] with Poppins is used
/// when it is given, else the one that Flutter brings.
Future<void> loadFonts(String folder) async {
  final material =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
      'material_fonts';
  for (final (family, files) in [
    ('MaterialIcons', ['$material/MaterialIcons-Regular.otf']),
    ('monospace', ['$material/Roboto-Bold.ttf']),
    (
      'Letters',
      folder.isEmpty
          ? [
              for (final weight in ['Regular', 'Medium', 'Bold', 'Italic'])
                '$material/Roboto-$weight.ttf',
            ]
          : [
              for (final weight in ['Regular', 'Medium', 'SemiBold'])
                '$folder/Poppins-$weight.ttf',
            ],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        File(file).readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    }
    await loader.load();
  }
}
