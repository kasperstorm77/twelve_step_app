/// Decides whether a ritual's calendar selection should follow the clock onto
/// a new calendar day.
///
/// `MorningRitualHome` and `EveningRitualHome` seed their selection from
/// `DateTime.now()` once and then live for as long as the app does: the router
/// keys them by app id, not by date. Left on the screen overnight, or resumed
/// from the background the next day, they would otherwise keep yesterday
/// selected, and only today can be written.
///
/// Returns the new day to select, or `null` to leave the selection alone:
/// - `selected` differs from `autoSelected`: the user picked a day by hand —
///   never override that.
/// - the calendar day has not changed: nothing to do.
/// - the person is in the middle of something: changing the date would reset
///   the running ritual or the form being filled in.
DateTime? rolledOverSelectedDay({
  required DateTime selected,
  required DateTime autoSelected,
  required DateTime now,
  required bool inProgress,
}) {
  if (inProgress) return null;
  if (!_sameDay(selected, autoSelected)) return null;
  if (_sameDay(autoSelected, now)) return null;
  return now;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
