import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../notifications/services/notifications_service.dart';
import '../../shared/localizations.dart';
import '../models/ritual_item.dart';
import 'alarm_sound.dart';

/// The alarm the phone rings for a timer that ends while the app is away. An
/// app on a locked phone is asleep and cannot ring itself.
abstract final class TimerAlarm {
  /// Device-local, like the permission it is about: not in the backup.
  static const _askedKey = 'morning_ritual_exact_alarm_asked';

  /// The other end is `TimerAlarm.kt`. A notification will not do there: a
  /// phone on silent keeps its sound back, also that of an alarm.
  static const _android = MethodChannel(
    'dk.stormstyrken.twelvestepsapp/timer_alarm',
  );

  /// Has the phone ring for [item] at [end]. False when it cannot: on a
  /// desktop, where the app goes on behind other windows, or without the
  /// permission an iPhone needs.
  static Future<bool> set(
    BuildContext context,
    RitualItem item,
    DateTime end,
  ) async {
    final title = item.name;
    final body = t(context, 'morning_ritual_timer_done');
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final channel = t(context, 'morning_ritual_type_timer');
        try {
          await _android.invokeMethod<void>('set', {
            'at': end.millisecondsSinceEpoch,
            'sound': item.soundEnabled
                ? alarmSoundFor(item.soundId).android.value
                : 0,
            'vibrate': item.vibrateEnabled,
            'title': title,
            'body': body,
            'channel': channel,
          });
          return true;
        } catch (e) {
          if (kDebugMode) print('TimerAlarm: not set: $e');
          return false;
        }
      case TargetPlatform.iOS:
        // iOS does not vibrate for a notification without a sound, so nobody
        // would notice it.
        return item.soundEnabled &&
            await NotificationsService.setTimerAlarm(
              end: end,
              title: title,
              body: body,
            );
      default:
        return false;
    }
  }

  /// Takes the alarm from the phone, also one that is ringing or shown. True
  /// when the phone has rung it.
  static Future<bool> takeBack() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return NotificationsService.takeTimerAlarmBack();
    }
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _android.invokeMethod<bool>('takeBack') ?? false;
    } catch (e) {
      if (kDebugMode) print('TimerAlarm: not taken back: $e');
      return false;
    }
  }

  /// The timer is over and the app still runs behind. A phone that may ring late
  /// is told to ring now.
  static Future<void> ringIfLate() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (await NotificationsService.mayRingOnTime()) return;
    try {
      await _android.invokeMethod<void>('ringNow');
    } catch (e) {
      if (kDebugMode) print('TimerAlarm: not rung: $e');
    }
  }

  /// Asks once whether timers may ring to the minute, which Android leaves to
  /// the person. Without it the phone may ring some minutes late.
  static Future<void> askForExactTime(BuildContext context) async {
    final settings = Hive.box<dynamic>('settings');
    if (settings.get(_askedKey) == true) return;
    if (await NotificationsService.mayRingOnTime()) return;
    if (!context.mounted) return;
    final allow = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t(context, 'morning_ritual_exact_alarm_title')),
        content: Text(t(context, 'morning_ritual_exact_alarm_message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t(context, 'not_now')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t(context, 'allow')),
          ),
        ],
      ),
    );
    if (allow == null) return; // Not answered: it may be asked again.
    await settings.put(_askedKey, true);
    if (allow) await NotificationsService.requestRingOnTime();
  }
}
