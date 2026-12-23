/// One backup, in Drive or on this device, known by its file name.
///
/// Drive and the local folder use the same names and the same retention, so
/// both live here.
class BackupFile {
  const BackupFile({
    required this.name,
    required this.date,
    this.id,
    this.created,
  });

  /// What every backup's name begins with.
  static const baseName = 'twelve_steps_backup';

  static final _datePattern = RegExp(
    r'(\d{4})-(\d{2})-(\d{2})(?:_(\d{2})-(\d{2})-(\d{2}))?',
  );

  /// Null when [name] is not the name of a backup.
  static BackupFile? tryParse(String? name, {String? id, DateTime? created}) {
    if (name == null || !name.startsWith(baseName)) return null;
    final match = _datePattern.firstMatch(name);
    if (match == null) return null;
    int part(int group) => int.parse(match.group(group) ?? '0');
    return BackupFile(
      name: name,
      date: DateTime(part(1), part(2), part(3), part(4), part(5), part(6)),
      id: id,
      created: created,
    );
  }

  /// `twelve_steps_backup_2025-12-03_14-30-15.json`
  static String nameFor(DateTime time) =>
      '${baseName}_${_day(time)}_'
      '${_two(time.hour)}-${_two(time.minute)}-${_two(time.second)}.json';

  final String name;

  /// The local time in the name, on the device that made it.
  final DateTime date;

  /// The file in Drive; null for a local backup.
  final String? id;

  /// When Drive received the file. Names follow each device's own clock and
  /// time zone, so this says which file is the newest.
  final DateTime? created;

  /// How the person sees it in the list.
  String get label => '${_day(date)} ${_two(date.hour)}:${_two(date.minute)}';

  static void sortNewestFirst(List<BackupFile> files) => files.sort(
    (a, b) => (b.created ?? b.date).compareTo(a.created ?? a.date),
  );

  /// The files that are no longer kept, out of [files].
  ///
  /// Kept are all of today, the newest of each of the 7 days before, and with
  /// [monthly] the newest of each month in the year before that.
  static List<BackupFile> outdated(
    Iterable<BackupFile> files, {
    required DateTime now,
    required bool monthly,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final week = DateTime(now.year, now.month, now.day - 7);
    final year = DateTime(now.year - 1, now.month, now.day);
    final kept = <String>{};
    bool keep(BackupFile file) {
      final date = file.date;
      if (!date.isBefore(today)) return true;
      if (!date.isBefore(week)) return kept.add(_day(date));
      if (!monthly || date.isBefore(year)) return false;
      return kept.add('${date.year}-${_two(date.month)}');
    }

    final newestFirst = [...files]..sort((a, b) => b.date.compareTo(a.date));
    return [
      for (final file in newestFirst)
        if (!keep(file)) file,
    ];
  }

  static String _day(DateTime time) =>
      '${time.year}-${_two(time.month)}-${_two(time.day)}';
  static String _two(int number) => number.toString().padLeft(2, '0');
}
