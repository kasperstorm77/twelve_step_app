import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:twelvestepsapp/agnosticism/models/barrier_power_pair.dart';
import 'package:twelvestepsapp/agnosticism/services/agnosticism_service.dart';

import 'support/hive_test_harness.dart';

/// Archive, restore and delete on the real box: the active pairs are numbered
/// from zero without a gap, and there are never more than five.
void main() {
  final service = AgnosticismService();
  late Box<BarrierPowerPair> box;

  setUp(() async {
    await openAllBoxes();
    box = Hive.box<BarrierPowerPair>('agnosticism_pairs');
  });
  tearDown(closeAllBoxes);

  Future<Map<String, String>> add(List<String> names) async => {
    for (final name in names)
      name: (await service.addPair(box, name, 'power')).id,
  };

  List<(String, int)> active() => [
    for (final pair in service.getActivePairs(box))
      (pair.barrier, pair.position),
  ];
  List<String> archived() => [
    for (final pair in service.getArchivedPairs(box)) pair.barrier,
  ];

  test('archiving a middle pair closes the gap', () async {
    final ids = await add(['a', 'b', 'c', 'd']);

    await service.archivePair(box, ids['b']!);

    expect(active(), [('a', 0), ('c', 1), ('d', 2)]);
    expect(archived(), ['b']);
    expect(box.get(ids['b']!)!.archivedAt, isNotNull);
  });

  test('a restored pair comes last', () async {
    final ids = await add(['a', 'b', 'c']);
    await service.archivePair(box, ids['a']!);

    expect(await service.restorePair(box, ids['a']!), isTrue);

    expect(active(), [('b', 0), ('c', 1), ('a', 2)]);
    expect(archived(), isEmpty);
    expect(box.get(ids['a']!)!.archivedAt, isNull);
  });

  test('there are never more than five active pairs', () async {
    final ids = await add(['a', 'b', 'c', 'd', 'e']);
    // One more is not lost: it goes to the archive.
    await add(['too many']);
    expect(active(), hasLength(5));
    expect(archived(), ['too many']);

    await service.archivePair(box, ids['c']!);
    await add(['f']);
    expect(await service.restorePair(box, ids['c']!), isFalse);

    expect(active(), [('a', 0), ('b', 1), ('d', 2), ('e', 3), ('f', 4)]);
    expect(archived(), ['c', 'too many']);
  });

  test('only an archived pair can be deleted', () async {
    final ids = await add(['a', 'b', 'c']);

    await service.deletePair(box, ids['b']!);
    expect(active(), [('a', 0), ('b', 1), ('c', 2)]);

    await service.archivePair(box, ids['b']!);
    await service.deletePair(box, ids['b']!);
    expect(active(), [('a', 0), ('c', 1)]);
    expect(archived(), isEmpty);
    expect(box.length, 2);
  });

  test('the newest archived pair is first', () async {
    final ids = await add(['a', 'b', 'c']);
    for (final name in ['b', 'c', 'a']) {
      await service.archivePair(box, ids[name]!);
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(archived(), ['a', 'c', 'b']);
  });
}
