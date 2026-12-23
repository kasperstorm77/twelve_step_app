import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'all_apps_drive_service.dart';

/// Service for managing app-wide settings like morning ritual auto-load
class AppSettingsService {
  static const String _settingsBoxName = 'settings';

  // Morning ritual settings keys
  static const String _morningRitualEnabledKey =
      'morning_ritual_auto_load_enabled';
  static const String _morningStartHourKey = 'morning_ritual_start_hour';
  static const String _morningStartMinuteKey = 'morning_ritual_start_minute';
  static const String _morningEndHourKey = 'morning_ritual_end_hour';
  static const String _morningEndMinuteKey = 'morning_ritual_end_minute';
  static const String _morningRitualLastForcedDateKey =
      'morning_ritual_last_forced_date';

  // 4th step settings keys
  static const String _fourthStepCompactViewEnabledKey =
      'fourth_step_compact_view_enabled';

  /// The auto-load window a user with nothing saved sees.
  ///
  /// Settings, restore and the General Settings page all read these two; don't
  /// inline an hour anywhere else.
  static const TimeOfDay defaultMorningStartTime = TimeOfDay(
    hour: 5,
    minute: 0,
  );
  static const TimeOfDay defaultMorningEndTime = TimeOfDay(hour: 9, minute: 0);

  static bool getFourthStepCompactViewEnabled() {
    try {
      final settingsBox = Hive.box(_settingsBoxName);
      return settingsBox.get(
            _fourthStepCompactViewEnabledKey,
            defaultValue: false,
          )
          as bool;
    } catch (e) {
      if (kDebugMode) {
        print(
          'AppSettingsService: Error getting 4th step compact view setting - $e',
        );
      }
      return false;
    }
  }

  static Future<void> setFourthStepCompactViewEnabled(bool enabled) async {
    try {
      await _writeFourthStepCompactView(enabled);
      AllAppsDriveService.instance.scheduleUploadFromBox();
    } catch (e) {
      if (kDebugMode) {
        print(
          'AppSettingsService: Error saving 4th step compact view setting - $e',
        );
      }
    }
  }

  static Future<void> _writeFourthStepCompactView(bool enabled) =>
      Hive.box(_settingsBoxName).put(_fourthStepCompactViewEnabledKey, enabled);

  /// Get morning ritual settings
  static Map<String, dynamic> getMorningRitualSettings() {
    try {
      final settingsBox = Hive.box(_settingsBoxName);

      final enabled =
          settingsBox.get(_morningRitualEnabledKey, defaultValue: false)
              as bool;
      final startHour =
          settingsBox.get(
                _morningStartHourKey,
                defaultValue: defaultMorningStartTime.hour,
              )
              as int;
      final startMinute =
          settingsBox.get(
                _morningStartMinuteKey,
                defaultValue: defaultMorningStartTime.minute,
              )
              as int;
      final endHour =
          settingsBox.get(
                _morningEndHourKey,
                defaultValue: defaultMorningEndTime.hour,
              )
              as int;
      final endMinute =
          settingsBox.get(
                _morningEndMinuteKey,
                defaultValue: defaultMorningEndTime.minute,
              )
              as int;

      return {
        'enabled': enabled,
        'startTime': TimeOfDay(hour: startHour, minute: startMinute),
        'endTime': TimeOfDay(hour: endHour, minute: endMinute),
      };
    } catch (e) {
      if (kDebugMode) {
        print('AppSettingsService: Error getting morning ritual settings - $e');
      }
      return {
        'enabled': false,
        'startTime': defaultMorningStartTime,
        'endTime': defaultMorningEndTime,
      };
    }
  }

  /// Save morning ritual settings and back them up
  static Future<void> saveMorningRitualSettings({
    required bool enabled,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
  }) async {
    try {
      await _writeMorningRitualSettings(
        enabled: enabled,
        startTime: startTime,
        endTime: endTime,
      );
      AllAppsDriveService.instance.scheduleUploadFromBox();

      if (kDebugMode) {
        print(
          'AppSettingsService: Saved morning ritual settings - enabled: $enabled, '
          'start: ${startTime.hour}:${startTime.minute}, end: ${endTime.hour}:${endTime.minute}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('AppSettingsService: Error saving morning ritual settings - $e');
      }
    }
  }

  static Future<void> _writeMorningRitualSettings({
    required bool enabled,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
  }) async {
    final settingsBox = Hive.box(_settingsBoxName);

    await settingsBox.put(_morningRitualEnabledKey, enabled);
    await settingsBox.put(_morningStartHourKey, startTime.hour);
    await settingsBox.put(_morningStartMinuteKey, startTime.minute);
    await settingsBox.put(_morningEndHourKey, endTime.hour);
    await settingsBox.put(_morningEndMinuteKey, endTime.minute);
  }

  /// Check if current time is within the morning ritual time window
  static bool isWithinMorningRitualWindow() {
    final settings = getMorningRitualSettings();
    final enabled = settings['enabled'] as bool;

    if (!enabled) return false;

    final now = TimeOfDay.now();
    final startTime = settings['startTime'] as TimeOfDay;
    final endTime = settings['endTime'] as TimeOfDay;

    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;

    return nowMinutes >= startMinutes && nowMinutes < endMinutes;
  }

  /// Check if we should force morning ritual (only once per day)
  /// Returns true if within window AND haven't forced today yet
  static bool shouldForceMorningRitual() {
    if (!isWithinMorningRitualWindow()) return false;

    try {
      final settingsBox = Hive.box(_settingsBoxName);
      final lastForcedDate =
          settingsBox.get(_morningRitualLastForcedDateKey) as String?;
      final today = DateTime.now().toIso8601String().substring(
        0,
        10,
      ); // YYYY-MM-DD

      // Already forced today
      if (lastForcedDate == today) {
        if (kDebugMode) {
          print('AppSettingsService: Already forced morning ritual today');
        }
        return false;
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('AppSettingsService: Error checking last forced date - $e');
      }
      return false;
    }
  }

  /// Mark that we've forced morning ritual today
  static Future<void> markMorningRitualForced() async {
    try {
      final settingsBox = Hive.box(_settingsBoxName);
      final today = DateTime.now().toIso8601String().substring(
        0,
        10,
      ); // YYYY-MM-DD
      await settingsBox.put(_morningRitualLastForcedDateKey, today);
      if (kDebugMode) {
        print('AppSettingsService: Marked morning ritual as forced for $today');
      }
    } catch (e) {
      if (kDebugMode) {
        print('AppSettingsService: Error marking morning ritual forced - $e');
      }
    }
  }

  /// Export settings for Drive sync
  static Map<String, dynamic> exportForSync() {
    final settings = getMorningRitualSettings();
    final startTime = settings['startTime'] as TimeOfDay;
    final endTime = settings['endTime'] as TimeOfDay;

    final result = <String, dynamic>{
      'morningRitualAutoLoadEnabled': settings['enabled'] as bool,
      'morningRitualStartTime':
          '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}:00',
      'morningRitualEndTime':
          '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}:00',
      'fourthStepCompactViewEnabled': getFourthStepCompactViewEnabled(),
    };

    // Device-portable UI preferences (added to sync coverage).
    try {
      final settingsBox = Hive.box(_settingsBoxName);
      final language = settingsBox.get('language') as String?;
      if (language != null && language.isNotEmpty) {
        result['language'] = language;
      }
      final selectedAppId = settingsBox.get('selected_app_id') as String?;
      if (selectedAppId != null && selectedAppId.isNotEmpty) {
        result['selectedAppId'] = selectedAppId;
      }
    } catch (e) {
      if (kDebugMode) {
        print('AppSettingsService: Error exporting UI prefs - $e');
      }
    }

    return result;
  }

  /// Import settings from Drive sync
  ///
  /// Settings this version cannot read are left out. A write that fails
  /// throws, so the restore around it puts every box back.
  static Future<void> importFromSync(Map<String, dynamic> data) async {
    final bool enabled;
    final bool compactViewEnabled;
    final TimeOfDay startTime;
    final TimeOfDay endTime;
    final String? language;
    final String? selectedAppId;
    try {
      enabled = data['morningRitualAutoLoadEnabled'] as bool? ?? false;
      compactViewEnabled =
          data['fourthStepCompactViewEnabled'] as bool? ?? false;
      startTime = _parseTime(
        data['morningRitualStartTime'] as String?,
        defaultMorningStartTime,
      );
      endTime = _parseTime(
        data['morningRitualEndTime'] as String?,
        defaultMorningEndTime,
      );
      language = data['language'] as String?;
      selectedAppId = data['selectedAppId'] as String?;
    } catch (e) {
      if (kDebugMode) {
        print('AppSettingsService: Error reading settings from sync - $e');
      }
      return;
    }

    await _writeMorningRitualSettings(
      enabled: enabled,
      startTime: startTime,
      endTime: endTime,
    );
    await _writeFourthStepCompactView(compactViewEnabled);

    // Restore device-portable UI preferences. Only write when present so an
    // older backup (without these keys) never clobbers the current value.
    // LocaleProvider reads the language again when the restore is done; the
    // tool is opened at the next launch.
    final settingsBox = Hive.box(_settingsBoxName);
    if (language != null && language.isNotEmpty) {
      await settingsBox.put('language', language);
    }
    if (selectedAppId != null && selectedAppId.isNotEmpty) {
      await settingsBox.put('selected_app_id', selectedAppId);
    }

    if (kDebugMode) {
      print('AppSettingsService: Imported morning ritual settings from sync');
    }
  }

  /// Reads "HH:MM:SS"; a part that is missing or no number is [fallback]'s.
  static TimeOfDay _parseTime(String? text, TimeOfDay fallback) {
    final parts = text?.split(':') ?? const <String>[];
    if (parts.length < 2) return fallback;
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? fallback.hour,
      minute: int.tryParse(parts[1]) ?? fallback.minute,
    );
  }
}
