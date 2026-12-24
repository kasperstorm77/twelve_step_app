import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/ritual_item.dart';
import '../models/morning_ritual_entry.dart';
import '../services/alarm_sound.dart';
import '../services/morning_randomizer_source.dart';
import '../services/morning_ritual_service.dart';
import '../services/timer_alarm.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/platform_helper.dart';
import '../../shared/utils/selected_day_rollover.dart';

class MorningRitualTodayTab extends StatefulWidget {
  final DateTime selectedDate;

  /// Start was pressed on a page still showing a day that is over.
  final VoidCallback? onDayOver;
  final ValueChanged<bool>? onRitualStartedChanged;

  const MorningRitualTodayTab({
    super.key,
    required this.selectedDate,
    this.now = DateTime.now,
    this.onDayOver,
    this.onRitualStartedChanged,
  });

  /// The clock, which a test replaces.
  final DateTime Function() now;

  @override
  State<MorningRitualTodayTab> createState() => MorningRitualTodayTabState();
}

/// A ritual belongs to the day it was started on, [MorningRitualTodayTab]'s
/// `selectedDate`, also when it is finished after midnight.
class MorningRitualTodayTabState extends State<MorningRitualTodayTab>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  // Ritual state
  bool _ritualStarted = false;
  List<RitualItem> _ritualItems = [];

  /// The step on the screen. Null while no ritual runs and once the last step
  /// is done.
  RitualItem? _currentItem;
  List<RitualItemRecord> _completedRecords = [];
  DateTime? _ritualStartedAt;

  /// This run's randomized readings, keyed by ritual item id. Drawn once when
  /// the ritual starts and then held: resume and "previous" must show the same
  /// reading, never a fresh draw.
  final Map<String, MorningRandomizerSelection> _randomizerSelections = {};

  // Timer state
  Timer? _timer;
  int _remainingSeconds = 0;

  /// When the running timer ends. Ticks stop while the phone sleeps or the app
  /// is in the background, so the time left is read from the clock.
  DateTime? _timerEnd;
  bool _timerPaused = false;
  bool get _timerRunning => _timerEnd != null;

  /// Set while the phone rings for the timer, because the app is away. Tells
  /// whether the phone took it.
  Future<bool>? _handedOver;

  /// Counts the alarms and their ends, so that a vibration under way notices
  /// that it is over.
  int _alarmTurn = 0;
  bool _alarmOn = false;

  /// Ends the sound: many alarm sounds repeat without end.
  Timer? _alarmEnd;

  /// One object, because every `listenable()` is a new one and only the one
  /// that was listened to can be left again.
  late final Listenable _boxes = Listenable.merge([
    MorningRitualService.ritualItemsBox.listenable(),
    MorningRitualService.entriesBox.listenable(),
  ]);

  /// A look at History or Settings must not end the timer.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _ritualItems = MorningRitualService.getActiveRitualItems();
    // Resume an in-progress ritual saved earlier today (survives navigating
    // away / switching apps / restarting the app).
    _maybeRestoreProgress();
    _boxes.addListener(_onBoxesChanged);
    WidgetsBinding.instance.addObserver(this);
    _loadReadings();
  }

  /// A finished day shows its reading in the language chosen now, which needs
  /// the catalogue.
  Future<void> _loadReadings() async {
    await MorningRandomizerSource.ensureLoaded();
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(MorningRitualTodayTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!sameDay(oldWidget.selectedDate, widget.selectedDate)) {
      _resetRitual();
      _ritualItems = MorningRitualService.getActiveRitualItems();
      // Returning to today should restore any in-progress ritual; other dates
      // simply have nothing to resume.
      _maybeRestoreProgress();
    } else if (_currentItem != null) {
      // Back from Settings, where the steps may have changed.
      _continueWithItemsOfNow();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _releaseTimer();
    _stopAlarm();
    _boxes.removeListener(_onBoxesChanged);
    super.dispose();
  }

  void _onBoxesChanged() {
    // A running ritual takes over changed steps when the person returns to it:
    // a restore empties the box for a moment, and an edit can take two steps.
    if (_ritualStarted || !mounted) return;
    setState(() => _ritualItems = MorningRitualService.getActiveRitualItems());
  }

  /// Tells the page after this frame whether a ritual runs, which hides the
  /// calendar. The page cannot rebuild while this tab is being built.
  void _reportAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRitualStartedChanged?.call(_ritualStarted);
    });
  }

  void _resetRitual() {
    _releaseTimer();
    _stopAlarm();
    setState(() {
      _ritualStarted = false;
      _currentItem = null;
      _completedRecords = [];
      _ritualStartedAt = null;
      _remainingSeconds = 0;
      _randomizerSelections.clear();
    });
    // NOTE: deliberately does NOT clear the persisted draft — switching to
    // another date must not wipe today's in-progress ritual.
  }

  /// Called when the app comes back: an unfinished ritual of an earlier day is
  /// over, unless the person was away for less than an hour or its timer still
  /// runs. Its draft is dropped by `loadProgress`.
  void dropRitualOfEarlierDay({required DateTime leftAt}) {
    if (!_ritualStarted || _isToday) return;
    if (widget.now().difference(leftAt) < const Duration(hours: 1)) return;
    if (_timerEnd?.isAfter(widget.now()) ?? false) return;
    _resetRitual();
    widget.onRitualStartedChanged?.call(false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden && _timerRunning) _handOver();
    if (state == AppLifecycleState.resumed) _takeBack();
  }

  /// Leaves the running timer with the phone. The ticks may go on for a while,
  /// but the end is the phone's to ring.
  Future<void> _handOver() async {
    if (_handedOver != null) return;
    final handedOver = _handedOver = TimerAlarm.set(
      context,
      _currentItem!,
      _timerEnd!,
    );
    if (await handedOver || _handedOver != handedOver) return;
    _endHandOver(rang: false);
  }

  Future<void> _takeBack() async {
    final handedOver = _handedOver;
    if (handedOver == null || !await handedOver) return;
    final rang = await TimerAlarm.takeBack();
    if (_handedOver != handedOver) return;
    _endHandOver(rang: rang);
    // Locked again before the phone had answered.
    final state = WidgetsBinding.instance.lifecycleState;
    if (_timerRunning &&
        (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused)) {
      _handOver();
    }
  }

  void _endHandOver({required bool rang}) {
    if (_timerRunning) _readClock();
    _handedOver = null;
    if (_remainingSeconds == 0 && !rang) _playAlarm();
  }

  /// Lets go of the timer, also of the phone's alarm for it. Every way out of a
  /// running timer goes through here.
  void _releaseTimer() {
    _stopCounting();
    final handedOver = _handedOver;
    _handedOver = null;
    handedOver?.then((taken) {
      if (taken) TimerAlarm.takeBack();
    });
  }

  /// Lets the screen sleep again.
  void _stopCounting() {
    _timer?.cancel();
    _timer = null;
    _timerEnd = null;
    _timerPaused = false;
    WakelockPlus.disable();
  }

  /// Silence the timer-end alarm. Called when the user moves on from an item
  /// (complete/skip/previous/start over) or leaves the page, and after half a
  /// minute.
  void _stopAlarm() {
    if (!_alarmOn) return;
    _alarmOn = false;
    _alarmTurn++;
    _alarmEnd?.cancel();
    // A desktop has neither plugin.
    FlutterRingtonePlayer().stop().ignore();
    Vibration.cancel().ignore();
  }

  /// Persist the current in-progress ritual so it can be resumed after the user
  /// navigates away. No-op once the last step is done.
  void _saveProgress() {
    if (_currentItem == null) return;
    MorningRitualService.saveProgress(
      date: widget.selectedDate,
      startedAt: _ritualStartedAt,
      records: _completedRecords,
      randomizerSelections: _randomizerSelections.values.toList(
        growable: false,
      ),
    );
  }

  /// Draw a reading for every randomized item that doesn't have one yet, and
  /// drop draws for items that are no longer part of the ritual.
  ///
  /// Only *missing* draws are made, so this is safe to call on start, on
  /// resume, and after "start over": the day's reading stays the day's
  /// reading. A source this build cannot resolve simply yields no selection
  /// and the item falls back to its own `prayerText`.
  Future<void> _ensureRandomizerSelections() async {
    final randomized = MorningRitualService.randomizedItems(_ritualItems);
    final liveIds = randomized.map((item) => item.id).toSet();
    _randomizerSelections.removeWhere((id, _) => !liveIds.contains(id));

    final missing = randomized
        .where((item) => !_randomizerSelections.containsKey(item.id))
        .toList(growable: false);
    if (missing.isEmpty) return;

    final localeCode = mounted
        ? Localizations.localeOf(context).languageCode
        : 'en';
    final picked = await MorningRitualService.pickRandomizerSelections(
      items: missing,
      localeCode: localeCode,
    );
    if (picked.isEmpty) return;
    if (!mounted) return;
    setState(() {
      for (final selection in picked) {
        _randomizerSelections[selection.ritualItemId] = selection;
      }
    });
    // Persist the draw immediately so a restart resumes the same reading.
    _saveProgress();
  }

  /// The text to read for [item]: the reading drawn for this run when the item
  /// is randomized, otherwise its own prayer text.
  String? _displayTextFor(RitualItem item) {
    final selection = _randomizerSelections[item.id];
    if (selection != null) return selection.selectedContentText;
    return item.prayerText;
  }

  /// The reading to show for a finished record. The stored snapshot is the
  /// truth — it is what the person actually read, and it may have been written
  /// by the other app — but when the option is still in this build's catalog
  /// we re-resolve it so history reads in the currently selected language.
  String _historyReadingText(RitualItemRecord record) {
    final snapshot = record.selectedContentText ?? '';
    final optionId = record.selectedContentId;
    if (optionId == null) return snapshot;
    final sourceId = MorningRitualService.getRitualItemById(
      record.ritualItemId,
    )?.randomizerSourceId;
    if (sourceId == null) return snapshot;
    return MorningRandomizerSource.textForOption(
          sourceId,
          optionId,
          Localizations.localeOf(context).languageCode,
        ) ??
        snapshot;
  }

  /// Resume an in-progress ritual that was saved earlier today. Only today's
  /// ritual can be in progress; an already-finished ritual or a draft from a
  /// previous day yields nothing to restore.
  void _maybeRestoreProgress() {
    // Reported in every case: the page still has what the last state said.
    _reportAfterFrame();
    if (!_isToday) return;
    // A finished ritual is stored as a real entry — that view wins.
    if (MorningRitualService.getEntryByDate(widget.selectedDate) != null) {
      return;
    }

    final progress = MorningRitualService.loadProgress(widget.now());
    if (progress == null) return;

    final startedAtStr = progress['startedAt'] as String?;
    _ritualStarted = true;
    _completedRecords = ((progress['records'] as List?) ?? const [])
        .map((j) => RitualItemRecord.fromJson(j as Map<String, dynamic>))
        .toList();
    _ritualStartedAt = startedAtStr != null
        ? (DateTime.tryParse(startedAtStr) ?? widget.now())
        : widget.now();

    // Restore the readings drawn when this ritual started, so resuming shows
    // the same text rather than a fresh draw. Any randomized item added since
    // the draft was saved gets its own draw.
    _randomizerSelections
      ..clear()
      ..addEntries(
        MorningRitualService.selectionsFromProgress(
          progress,
        ).map((s) => MapEntry(s.ritualItemId, s)),
      );
    _continueWithItemsOfNow();
  }

  bool _isDone(RitualItem item) =>
      _completedRecords.any((record) => record.ritualItemId == item.id);

  /// Goes on with the ritual on the steps as they are now: the step on the
  /// screen if it is still there, else the first one without a record. Steps
  /// are known by id, because Settings can move and delete them.
  void _continueWithItemsOfNow() {
    _ritualItems = MorningRitualService.getActiveRitualItems();
    if (_ritualItems.isEmpty) {
      // "Clear all" leaves the draft behind, so its records are not saved.
      _resetRitual();
      MorningRitualService.clearProgress();
      _reportAfterFrame();
      return;
    }

    final before = _currentItem;
    _currentItem =
        _ritualItems.where((item) => item.id == before?.id).firstOrNull ??
        _nextItem;
    final current = _currentItem;
    // A timer goes on, unless it is another one now.
    if (current?.id != before?.id ||
        current?.type != before?.type ||
        current?.durationSeconds != before?.durationSeconds) {
      _stopAlarm();
      _setupCurrentItem();
    }
    // Deferred: this can run in initState, where reading the locale asserts,
    // and while the page is being built, which must not be told then.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_ritualStarted) return;
      if (current == null) {
        _finishRitual();
      } else {
        // Only fills in a reading for an item added meanwhile.
        _ensureRandomizerSelections();
      }
    });
  }

  RitualItem? get _nextItem =>
      _ritualItems.where((item) => !_isDone(item)).firstOrNull;

  bool get _isToday => sameDay(widget.selectedDate, widget.now());

  Future<void> _startRitual() async {
    if (!_isToday) {
      // The page was left open over midnight. It moves on to the new day.
      widget.onDayOver?.call();
      return;
    }

    setState(() {
      _ritualStarted = true;
      _ritualStartedAt = widget.now();
      _completedRecords = [];
      _randomizerSelections.clear();
      _currentItem = _nextItem;
      _setupCurrentItem();
    });

    // Notify parent that ritual has started
    widget.onRitualStartedChanged?.call(true);

    await _ensureRandomizerSelections();
    if (!mounted) return;
    _saveProgress();
    if (_ritualItems.any((item) => item.type == RitualItemType.timer)) {
      await TimerAlarm.askForExactTime(context);
    }
  }

  /// Puts the timer of the current step at its full time.
  void _setupCurrentItem() {
    _releaseTimer();
    _remainingSeconds = _currentItem?.type == RitualItemType.timer
        ? _currentItem!.durationSeconds ?? 0
        : 0;
  }

  void _startTimer() {
    _releaseTimer();
    // Enable wake lock to keep screen on during timer
    WakelockPlus.enable();
    setState(() {
      _timerEnd = widget.now().add(Duration(seconds: _remainingSeconds));
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _readClock());
  }

  /// Brings the running timer up to now, and ends it when its time is over.
  void _readClock() {
    final left = _timerEnd!.difference(widget.now()).inMilliseconds / 1000;
    setState(() {
      if (left.round() > _remainingSeconds) {
        // The phone's clock was set back: go on from what was left.
        _timerEnd = widget.now().add(Duration(seconds: _remainingSeconds));
      } else {
        _remainingSeconds = max(0, left.round());
      }
      if (_remainingSeconds == 0) _stopCounting();
    });
    if (_remainingSeconds > 0) return;
    _handedOver == null ? _playAlarm() : TimerAlarm.ringIfLate();
  }

  void _pauseTimer() {
    _readClock();
    if (!_timerRunning) return;
    setState(() {
      _releaseTimer();
      _timerPaused = true;
    });
  }

  void _stopTimer() => setState(_setupCurrentItem);

  Future<void> _playAlarm() async {
    final turn = ++_alarmTurn;
    _alarmOn = true;
    _alarmEnd?.cancel();
    _alarmEnd = Timer(const Duration(seconds: 30), _stopAlarm);
    final item = _currentItem;
    final vibrateEnabled = item?.vibrateEnabled ?? true;
    final soundEnabled = item?.soundEnabled ?? true;

    if (soundEnabled) {
      // flutter_ringtone_player declares android + ios only, so on desktop the
      // call below would just throw MissingPluginException. Go straight to the
      // system alert there; the settings dialog says so up front.
      if (PlatformHelper.isDesktop) {
        SystemSound.play(SystemSoundType.alert);
      } else {
        final sound = alarmSoundFor(item?.soundId);
        try {
          // Use flutter_ringtone_player to play the chosen system sound.
          // This works reliably on both Android and iOS.
          // `looping: false` does not end a tone that repeats by itself;
          // `_alarmEnd` does. `_stopAlarm()` silences it before that when the
          // user advances to the next item or leaves the page (see dispose).
          await FlutterRingtonePlayer().play(
            android: sound.android,
            ios: sound.ios,
            looping: false,
            volume: 1.0,
            // Only the alarm choice takes the alarm audio stream; a
            // notification or ringtone should follow its own stream volume.
            asAlarm: sound.asAlarm,
          );
          // The person moved on before the sound had begun.
          if (turn != _alarmTurn) FlutterRingtonePlayer().stop().ignore();
        } catch (e) {
          // Fallback to system sound if ringtone player fails
          debugPrint('FlutterRingtonePlayer failed: $e');
          SystemSound.play(SystemSoundType.alert);
        }
      }
    }

    if (!vibrateEnabled) return;

    // Three strong pulses, which end when the person moves on.
    final hasVibrator = await Vibration.hasVibrator();
    final hasAmplitude = hasVibrator && await Vibration.hasAmplitudeControl();
    for (var pulse = 0; pulse < 3; pulse++) {
      if (turn != _alarmTurn) return;
      if (hasVibrator) {
        await Vibration.vibrate(
          duration: 500,
          // -1 is the phone's own strength.
          amplitude: hasAmplitude ? 255 : -1,
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
      } else {
        HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  Future<void> _completeCurrentItem() async {
    final wasRunning = _timerRunning;
    // Paused while the question below is open.
    if (wasRunning) _pauseTimer();
    final item = _currentItem;
    if (item == null) return;

    var status = RitualItemStatus.completed;
    if (item.type == RitualItemType.timer && _remainingSeconds > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t(context, 'morning_ritual_timer_early_complete_title')),
          content: Text(
            t(context, 'morning_ritual_timer_early_complete_message'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t(context, 'no')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(t(context, 'yes')),
            ),
          ],
        ),
      );

      // The ritual can have ended behind the question, on a new day.
      if (!mounted || _currentItem?.id != item.id) return;
      if (confirmed != true) {
        if (wasRunning) _startTimer();
        return;
      }

      status = RitualItemStatus.skipped;
    }

    _record(
      item,
      status,
      actualSeconds: item.type == RitualItemType.timer
          ? (item.durationSeconds ?? 0) - _remainingSeconds
          : null,
    );
  }

  void _skipCurrentItem() {
    final item = _currentItem;
    if (item != null) _record(item, RitualItemStatus.skipped);
  }

  /// Records [item] and goes on to the next step, or finishes the ritual.
  void _record(RitualItem item, RitualItemStatus status, {int? actualSeconds}) {
    _stopAlarm();
    final selection = _randomizerSelections[item.id];
    setState(() {
      _completedRecords.add(
        RitualItemRecord(
          ritualItemId: item.id,
          ritualItemName: item.name,
          status: status,
          actualDurationSeconds: actualSeconds,
          originalDurationSeconds: item.type == RitualItemType.timer
              ? item.durationSeconds
              : null,
          // What was read or, when skipped, offered. Static items have none.
          selectedContentId: selection?.selectedContentId,
          selectedContentText: selection?.selectedContentText,
        ),
      );
      _currentItem = _nextItem;
      _setupCurrentItem();
    });

    if (_currentItem == null) {
      _finishRitual();
    } else {
      _saveProgress();
    }
  }

  /// The step done last that still exists.
  RitualItem? get _previousItem {
    for (final record in _completedRecords.reversed) {
      for (final item in _ritualItems) {
        if (item.id == record.ritualItemId) return item;
      }
    }
    return null;
  }

  void _goToPreviousItem() {
    final previous = _previousItem;
    if (previous == null) return;

    _stopAlarm();
    setState(() {
      _completedRecords.removeWhere((r) => r.ritualItemId == previous.id);
      _currentItem = previous;
      _setupCurrentItem();
    });
    _saveProgress();
  }

  Future<void> _startOver() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t(context, 'morning_ritual_start_over')),
        content: Text(t(context, 'morning_ritual_start_over_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t(context, 'cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade900,
              foregroundColor: Colors.white,
            ),
            child: Text(t(context, 'morning_ritual_start_over')),
          ),
        ],
      ),
    );

    // The ritual can have ended behind the question, on a new day.
    if (confirmed == true && mounted && _currentItem != null) {
      _stopAlarm();
      setState(() {
        _completedRecords = [];
        _ritualStartedAt = widget.now();
        _currentItem = _nextItem;
        _setupCurrentItem();
      });
      _saveProgress();
    }
  }

  Future<void> _finishRitual() async {
    final entry = MorningRitualEntry(
      date: widget.selectedDate,
      items: _completedRecords,
      startedAt: _ritualStartedAt,
      completedAt: widget.now(),
    );

    await MorningRitualService.saveEntry(entry);
    // The ritual is finished and persisted as a real (synced) entry — drop the
    // device-local in-progress draft so it can't be resumed.
    await MorningRitualService.clearProgress();

    // The person may have left the screen while this was saved.
    if (mounted) {
      setState(() {
        _ritualStarted = false;
        _ritualItems = MorningRitualService.getActiveRitualItems();
      });
    }

    // Notify parent that ritual has ended
    widget.onRitualStartedChanged?.call(false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'morning_ritual_completed'))),
      );
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Check if there's already an entry for this date
    final existingEntry = MorningRitualService.getEntryByDate(
      widget.selectedDate,
    );

    if (existingEntry != null) {
      return _buildCompletedView(existingEntry);
    }

    if (_ritualStarted) return _buildRitualView();
    return _isToday ? _buildStartView() : _buildPastDateView();
  }

  Widget _buildStartView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wb_sunny,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              t(context, 'morning_ritual_ready'),
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              t(
                context,
                'morning_ritual_items_count',
              ).replaceAll('%count%', _ritualItems.length.toString()),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _ritualItems.isNotEmpty ? _startRitual : null,
              icon: const Icon(Icons.play_arrow),
              label: Text(t(context, 'morning_ritual_start')),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            if (_ritualItems.isEmpty) ...[
              const SizedBox(height: 16),
              Text(
                t(context, 'morning_ritual_add_items_hint'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRitualView() {
    final item = _currentItem;
    if (item == null) return const SizedBox.shrink();
    final done = _ritualItems.where(_isDone).length;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).padding.bottom + 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Progress indicator
          LinearProgressIndicator(value: done / _ritualItems.length),
          const SizedBox(height: 8),
          Text(
            '${done + 1} / ${_ritualItems.length}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),

          // Current item card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    item.type == RitualItemType.timer
                        ? Icons.timer
                        : Icons.menu_book,
                    size: 48,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  if (item.type == RitualItemType.timer) ...[
                    // Timer display
                    Text(
                      _formatTime(_remainingSeconds),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Timer controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!_timerRunning && !_timerPaused)
                          ElevatedButton.icon(
                            // Nothing is left to run after the end.
                            onPressed: _remainingSeconds > 0
                                ? _startTimer
                                : null,
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              t(context, 'morning_ritual_timer_start'),
                            ),
                          )
                        else if (_timerRunning)
                          ElevatedButton.icon(
                            onPressed: _pauseTimer,
                            icon: const Icon(Icons.pause),
                            label: Text(
                              t(context, 'morning_ritual_timer_pause'),
                            ),
                          )
                        else
                          ElevatedButton.icon(
                            onPressed: _startTimer,
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              t(context, 'morning_ritual_timer_resume'),
                            ),
                          ),
                        const SizedBox(width: 8),
                        if (_timerRunning || _timerPaused)
                          OutlinedButton.icon(
                            onPressed: _stopTimer,
                            icon: const Icon(Icons.stop),
                            label: Text(
                              t(context, 'morning_ritual_timer_stop'),
                            ),
                          ),
                      ],
                    ),
                  ] else ...[
                    // Prayer text — the reading drawn for this run when the
                    // item is randomized, otherwise the item's own text.
                    if (_displayTextFor(item)?.isNotEmpty ?? false)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _displayTextFor(item)!,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(fontStyle: FontStyle.italic),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _skipCurrentItem,
                  icon: const Icon(Icons.skip_next),
                  label: Text(t(context, 'morning_ritual_skip')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange.shade900,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _completeCurrentItem,
                  icon: const Icon(Icons.check),
                  label: Text(t(context, 'morning_ritual_complete')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Previous and Start Over buttons
          Row(
            children: [
              // Previous button (only show if there is one)
              if (_previousItem != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _goToPreviousItem,
                    icon: const Icon(Icons.arrow_back),
                    label: Text(t(context, 'morning_ritual_previous')),
                  ),
                ),
              if (_previousItem != null) const SizedBox(width: 16),
              // Start Over button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _startOver,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(t(context, 'morning_ritual_start_over')),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The step of [entry] that offered the day's reading, done or skipped.
  RitualItemRecord? _readingOfTheDay(MorningRitualEntry entry) {
    for (final record in entry.items) {
      if (record.selectedContentText == null ||
          record.status == RitualItemStatus.missed) {
        continue;
      }
      final item = MorningRitualService.getRitualItemById(record.ritualItemId);
      if (item?.randomizerSourceId != null) return record;
    }
    return null;
  }

  Widget _buildCompletedView(MorningRitualEntry entry) {
    final reading = _readingOfTheDay(entry);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).padding.bottom + 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: entry.isFullyCompleted
                ? Colors.green.withValues(alpha: 0.1)
                : Colors.orange.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(
                    entry.isFullyCompleted ? Icons.check_circle : Icons.info,
                    size: 48,
                    color: entry.isFullyCompleted
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry.isFullyCompleted
                        ? t(context, 'morning_ritual_fully_completed')
                        : t(context, 'morning_ritual_partially_completed'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${entry.completedCount} ${t(context, 'morning_ritual_completed_label')}, ${entry.skippedCount} ${t(context, 'morning_ritual_skipped_label')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (reading != null) ...[
            Card(
              key: const ValueKey('reading-of-the-day'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      reading.ritualItemName,
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _historyReadingText(reading),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          ...entry.items.map(
            (record) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  record.status == RitualItemStatus.completed
                      ? Icons.check_circle
                      : record.status == RitualItemStatus.skipped
                      ? Icons.cancel
                      : Icons.remove_circle,
                  color: record.status == RitualItemStatus.completed
                      ? Colors.green
                      : Colors.red,
                ),
                title: Text(
                  record.originalDurationSeconds != null
                      ? '${record.ritualItemName} (${record.formattedDuration})'
                      : record.ritualItemName,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t(context, record.status.labelKey())),
                    // What was actually read that day. Rendered in the current
                    // language when the option is still in the catalog, so
                    // history follows the EN/DA switch; otherwise the stored
                    // snapshot stands (it may come from the other app).
                    if (record.selectedContentText != null && record != reading)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _historyReadingText(record),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                  ],
                ),
                isThreeLine:
                    record.selectedContentText != null && record != reading,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastDateView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy,
              size: 64,
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              t(context, 'morning_ritual_no_entry'),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
