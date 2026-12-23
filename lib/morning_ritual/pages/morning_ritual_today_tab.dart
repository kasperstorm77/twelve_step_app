import 'dart:async';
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
import '../../shared/localizations.dart';
import '../../shared/utils/platform_helper.dart';

class MorningRitualTodayTab extends StatefulWidget {
  final DateTime selectedDate;
  final VoidCallback? onRitualCompleted;
  final ValueChanged<bool>? onRitualStartedChanged;

  const MorningRitualTodayTab({
    super.key,
    required this.selectedDate,
    this.onRitualCompleted,
    this.onRitualStartedChanged,
  });

  @override
  State<MorningRitualTodayTab> createState() => _MorningRitualTodayTabState();
}

class _MorningRitualTodayTabState extends State<MorningRitualTodayTab> {
  // Ritual state
  bool _ritualStarted = false;
  int _currentItemIndex = 0;
  List<RitualItem> _ritualItems = [];
  List<RitualItemRecord> _completedRecords = [];
  DateTime? _ritualStartedAt;

  /// This run's randomized readings, keyed by ritual item id. Drawn once when
  /// the ritual starts and then held: resume and "previous" must show the same
  /// reading, never a fresh draw.
  final Map<String, MorningRandomizerSelection> _randomizerSelections = {};

  // Timer state
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _timerRunning = false;
  bool _timerPaused = false;

  @override
  void initState() {
    super.initState();
    _loadRitualItems();
    // Resume an in-progress ritual saved earlier today (survives navigating
    // away / switching apps / restarting the app).
    _maybeRestoreProgress();
    // Listen to ritual items box for changes (e.g., after sync)
    MorningRitualService.ritualItemsBox.listenable().addListener(
      _onRitualItemsChanged,
    );
  }

  @override
  void didUpdateWidget(MorningRitualTodayTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate) {
      _resetRitual();
      _loadRitualItems();
      // Returning to today should restore any in-progress ritual; other dates
      // simply have nothing to resume.
      _maybeRestoreProgress();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopAlarmSound();
    // Ensure wake lock is disabled when leaving the page
    WakelockPlus.disable();
    MorningRitualService.ritualItemsBox.listenable().removeListener(
      _onRitualItemsChanged,
    );
    super.dispose();
  }

  void _onRitualItemsChanged() {
    // Only reload if ritual hasn't started yet (don't interrupt ongoing ritual)
    if (!_ritualStarted && mounted) {
      _loadRitualItems();
    }
  }

  void _loadRitualItems() {
    setState(() {
      _ritualItems = MorningRitualService.getActiveRitualItems();
    });
  }

  void _resetRitual() {
    _timer?.cancel();
    _stopAlarmSound();
    setState(() {
      _ritualStarted = false;
      _currentItemIndex = 0;
      _completedRecords = [];
      _ritualStartedAt = null;
      _remainingSeconds = 0;
      _timerRunning = false;
      _timerPaused = false;
      _randomizerSelections.clear();
    });
    // NOTE: deliberately does NOT clear the persisted draft — switching to
    // another date must not wipe today's in-progress ritual.
  }

  /// Silence the timer-end alarm. Called when the user moves on from an item
  /// (complete/skip/previous/start over) or leaves the page, so the alarm
  /// plays to its natural end otherwise instead of being cut off mid-sound.
  void _stopAlarmSound() {
    FlutterRingtonePlayer().stop();
  }

  /// Persist the current in-progress ritual so it can be resumed after the user
  /// navigates away. No-op unless a ritual is actually running for today.
  void _saveProgress() {
    if (!_ritualStarted || !_isToday) return;
    MorningRitualService.saveProgress(
      date: widget.selectedDate,
      currentItemIndex: _currentItemIndex,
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
    if (!_isToday) return;
    // A finished ritual is stored as a real entry — that view wins.
    if (MorningRitualService.getEntryByDate(widget.selectedDate) != null) {
      return;
    }
    if (_ritualItems.isEmpty) return;

    final progress = MorningRitualService.loadProgress(DateTime.now());
    if (progress == null) return;

    final records = ((progress['records'] as List?) ?? const [])
        .map((j) => RitualItemRecord.fromJson(j as Map<String, dynamic>))
        .toList();
    var index = (progress['currentItemIndex'] as int?) ?? records.length;
    if (index < 0) index = 0;
    // The active items may have changed since the draft was saved. If the
    // resume point is past the end there is nothing meaningful to resume.
    if (index >= _ritualItems.length) {
      MorningRitualService.clearProgress();
      return;
    }

    final startedAtStr = progress['startedAt'] as String?;
    _ritualStarted = true;
    _completedRecords = records;
    _currentItemIndex = index;
    _ritualStartedAt = startedAtStr != null
        ? (DateTime.tryParse(startedAtStr) ?? DateTime.now())
        : DateTime.now();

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

    // Initialise the current item (e.g. timer display). The current timer item
    // resumes at the start of that item; already-completed items are preserved.
    _setupCurrentItem();

    // Tell the parent the ritual is in progress (hides the calendar). Deferred
    // so we never call the parent's setState during this build — and so the
    // locale lookup inside `_ensureRandomizerSelections` is legal: this method
    // runs from initState, where reading an inherited widget asserts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onRitualStartedChanged?.call(true);
      // The draft normally carries every draw already; this only fills in a
      // randomized item added since the draft was written.
      _ensureRandomizerSelections();
    });
  }

  bool get _isToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );
    return today == selected;
  }

  RitualItem? get _currentItem {
    if (_currentItemIndex < _ritualItems.length) {
      return _ritualItems[_currentItemIndex];
    }
    return null;
  }

  Future<void> _startRitual() async {
    if (_ritualItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'morning_ritual_no_items_to_start'))),
      );
      return;
    }

    setState(() {
      _ritualStarted = true;
      _ritualStartedAt = DateTime.now();
      _currentItemIndex = 0;
      _completedRecords = [];
      _randomizerSelections.clear();
    });

    // Notify parent that ritual has started
    widget.onRitualStartedChanged?.call(true);

    // Draw today's randomized readings before the first item is shown.
    await _ensureRandomizerSelections();
    if (!mounted) return;

    _setupCurrentItem();
    _saveProgress();
  }

  void _setupCurrentItem() {
    final item = _currentItem;
    if (item == null) return;

    if (item.type == RitualItemType.timer) {
      setState(() {
        _remainingSeconds = item.durationSeconds ?? 0;
        _timerRunning = false;
        _timerPaused = false;
      });
    }
  }

  void _startTimer() {
    // Enable wake lock to keep screen on during timer
    WakelockPlus.enable();

    setState(() {
      _timerRunning = true;
      _timerPaused = false;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        _timer?.cancel();
        _playAlarm();
        setState(() {
          _timerRunning = false;
        });
        // Disable wake lock when timer completes
        WakelockPlus.disable();
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    // Disable wake lock when timer is paused (only keep screen on while actively running)
    WakelockPlus.disable();
    setState(() {
      _timerRunning = false;
      _timerPaused = true;
    });
  }

  void _resumeTimer() {
    _startTimer();
  }

  void _stopTimer() {
    _timer?.cancel();
    // Disable wake lock when timer is stopped
    WakelockPlus.disable();
    setState(() {
      _timerRunning = false;
      _timerPaused = false;
    });
  }

  Future<void> _playAlarm() async {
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
          // `looping: false` lets the alarm tone play once to its natural end —
          // we deliberately do NOT force-stop it after a fixed delay, which used
          // to truncate the sound. It is silenced by `_stopAlarmSound()` when the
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
        } catch (e) {
          // Fallback to system sound if ringtone player fails
          debugPrint('FlutterRingtonePlayer failed: $e');
          SystemSound.play(SystemSoundType.alert);
        }
      }
    }

    if (!vibrateEnabled) return;

    // Check if device has vibrator and use strong pattern
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      // Vibrate with pattern: vibrate 500ms, pause 200ms, repeat 3 times
      final hasAmplitude = await Vibration.hasAmplitudeControl();
      if (hasAmplitude == true) {
        // Use maximum amplitude for clear feedback
        await Vibration.vibrate(duration: 500, amplitude: 255);
        await Future.delayed(const Duration(milliseconds: 300));
        await Vibration.vibrate(duration: 500, amplitude: 255);
        await Future.delayed(const Duration(milliseconds: 300));
        await Vibration.vibrate(duration: 500, amplitude: 255);
      } else {
        // Fallback for devices without amplitude control
        await Vibration.vibrate(duration: 500);
        await Future.delayed(const Duration(milliseconds: 300));
        await Vibration.vibrate(duration: 500);
        await Future.delayed(const Duration(milliseconds: 300));
        await Vibration.vibrate(duration: 500);
      }
    } else {
      // Fallback to haptic feedback if no vibrator
      HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 200));
      HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 200));
      HapticFeedback.heavyImpact();
    }
  }

  Future<void> _completeCurrentItem() async {
    final item = _currentItem;
    if (item == null) return;

    final wasRunningBeforeConfirm = _timerRunning;
    final wasPausedBeforeConfirm = _timerPaused;

    var status = RitualItemStatus.completed;
    if (item.type == RitualItemType.timer && _remainingSeconds > 0) {
      // Pause while asking for confirmation. If the user cancels, resume.
      if (_timerRunning) {
        _pauseTimer();
      } else {
        // Ensure we treat this as paused while the dialog is open.
        setState(() {
          _timerPaused = true;
          _timerRunning = false;
        });
      }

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

      if (!mounted) return;
      if (confirmed != true) {
        // Resume exactly where we left off.
        if (wasRunningBeforeConfirm) {
          _resumeTimer();
        } else {
          // Restore prior paused/not-started state.
          setState(() {
            _timerPaused = wasPausedBeforeConfirm;
            _timerRunning = false;
          });
        }
        return;
      }

      status = RitualItemStatus.skipped;
    }

    _timer?.cancel();
    _stopAlarmSound();

    final selection = _randomizerSelections[item.id];
    final record = RitualItemRecord(
      ritualItemId: item.id,
      ritualItemName: item.name,
      status: status,
      actualDurationSeconds: item.type == RitualItemType.timer
          ? (item.durationSeconds ?? 0) - _remainingSeconds
          : null,
      originalDurationSeconds: item.type == RitualItemType.timer
          ? item.durationSeconds
          : null,
      // History keeps what was actually read. Static items snapshot nothing.
      selectedContentId: selection?.selectedContentId,
      selectedContentText: selection?.selectedContentText,
    );

    setState(() {
      _completedRecords.add(record);
      _currentItemIndex++;
      _timerRunning = false;
      _timerPaused = false;
      _remainingSeconds = 0;
    });

    if (_currentItemIndex >= _ritualItems.length) {
      _finishRitual();
    } else {
      _setupCurrentItem();
      _saveProgress();
    }
  }

  void _skipCurrentItem() {
    final item = _currentItem;
    if (item == null) return;

    _timer?.cancel();
    _stopAlarmSound();

    final selection = _randomizerSelections[item.id];
    final record = RitualItemRecord(
      ritualItemId: item.id,
      ritualItemName: item.name,
      status: RitualItemStatus.skipped,
      originalDurationSeconds: item.type == RitualItemType.timer
          ? item.durationSeconds
          : null,
      // A skipped reading still records what was offered.
      selectedContentId: selection?.selectedContentId,
      selectedContentText: selection?.selectedContentText,
    );

    setState(() {
      _completedRecords.add(record);
      _currentItemIndex++;
      _timerRunning = false;
      _timerPaused = false;
      _remainingSeconds = 0;
    });

    if (_currentItemIndex >= _ritualItems.length) {
      _finishRitual();
    } else {
      _setupCurrentItem();
      _saveProgress();
    }
  }

  void _goToPreviousItem() {
    if (_currentItemIndex <= 0) return;

    _timer?.cancel();
    _stopAlarmSound();

    setState(() {
      // Remove the last completed record (we're going back)
      if (_completedRecords.isNotEmpty) {
        _completedRecords.removeLast();
      }
      _currentItemIndex--;
      _timerRunning = false;
      _timerPaused = false;
      _remainingSeconds = 0;
    });

    _setupCurrentItem();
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

    if (confirmed == true && mounted) {
      _timer?.cancel();
      _stopAlarmSound();
      setState(() {
        _currentItemIndex = 0;
        _completedRecords = [];
        _ritualStartedAt = DateTime.now();
        _timerRunning = false;
        _timerPaused = false;
        _remainingSeconds = 0;
      });
      _setupCurrentItem();
      _saveProgress();
    }
  }

  Future<void> _finishRitual() async {
    final entry = MorningRitualEntry(
      date: widget.selectedDate,
      items: _completedRecords,
      startedAt: _ritualStartedAt,
      completedAt: DateTime.now(),
    );

    await MorningRitualService.saveEntry(entry);
    // The ritual is finished and persisted as a real (synced) entry — drop the
    // device-local in-progress draft so it can't be resumed.
    await MorningRitualService.clearProgress();

    // The person may have left the screen while this was saved.
    if (mounted) {
      setState(() {
        _ritualStarted = false;
      });
    }

    // Notify parent that ritual has ended
    widget.onRitualStartedChanged?.call(false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'morning_ritual_completed'))),
      );
      widget.onRitualCompleted?.call();
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // Check if there's already an entry for this date
    final existingEntry = MorningRitualService.getEntryByDate(
      widget.selectedDate,
    );

    if (existingEntry != null) {
      return _buildCompletedView(existingEntry);
    }

    if (!_isToday) {
      return _buildPastDateView();
    }

    if (!_ritualStarted) {
      return _buildStartView();
    }

    return _buildRitualView();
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
          LinearProgressIndicator(
            value: _currentItemIndex / _ritualItems.length,
          ),
          const SizedBox(height: 8),
          Text(
            '${_currentItemIndex + 1} / ${_ritualItems.length}',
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
                            onPressed: _startTimer,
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
                            onPressed: _resumeTimer,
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
                  onPressed: () => _completeCurrentItem(),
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
              // Previous button (only show if not on first item)
              if (_currentItemIndex > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _goToPreviousItem,
                    icon: const Icon(Icons.arrow_back),
                    label: Text(t(context, 'morning_ritual_previous')),
                  ),
                ),
              if (_currentItemIndex > 0) const SizedBox(width: 16),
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
