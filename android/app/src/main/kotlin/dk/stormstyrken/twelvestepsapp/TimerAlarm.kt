package dk.stormstyrken.twelvestepsapp

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator

/**
 * Rings a ritual timer that ends while the app is away.
 *
 * Not a notification with a sound: a phone on silent keeps that back, also the
 * alarm sound, which people expect to hear from a timer.
 */
class TimerAlarm : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Without it the app took the alarm back while it was on its way here.
        val alarm = waiting(context) ?: return
        alarm.cancel()
        show(context, intent)
        ring(context, intent)
        // Many alarm sounds repeat without end, so it has to be ended here.
        // Until this is finished, Android neither freezes nor stops the app. It
        // brings no other broadcast either, so a swipe is looked for.
        val ringing = goAsync()
        val handler = Handler(Looper.getMainLooper())
        val began = SystemClock.elapsedRealtime()
        var shown = false
        handler.postDelayed(object : Runnable {
            override fun run() {
                val time = SystemClock.elapsedRealtime() - began
                val showing = isShowing(context)
                val swiped = shown && !showing
                shown = showing
                // After 3 seconds the sound has begun and the pulses are over.
                val over = time > 3000 && ringtone?.isPlaying != true
                if (swiped || over || time > LONGEST) {
                    silence(context)
                    ringing.finish()
                } else {
                    handler.postDelayed(this, 500)
                }
            }
        }, 500)
    }

    companion object {
        private const val CHANNEL = "ritual_timer"
        private const val NOTIFICATION = -1

        /** In milliseconds. Android gives a receiver up after 60 seconds. */
        private const val LONGEST = 30_000L
        private val PULSES = longArrayOf(0, 500, 300, 500, 300, 500)

        private var ringtone: Ringtone? = null

        /** Leaves the alarm in [timer] with the phone, for its time "at". */
        fun set(context: Context, timer: Intent) {
            val alarms = context.getSystemService(AlarmManager::class.java)
            val alarm = PendingIntent.getBroadcast(
                context,
                0,
                timer.setClass(context, TimerAlarm::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val at = timer.getLongExtra("at", 0)
            if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm)
            } else {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm)
            }
        }

        /** Takes the alarm back, also one that rings. True when it has rung. */
        fun takeBack(context: Context): Boolean {
            val alarm = waiting(context)
            if (alarm != null) {
                context.getSystemService(AlarmManager::class.java).cancel(alarm)
                alarm.cancel()
            }
            silence(context)
            context.getSystemService(NotificationManager::class.java)
                .cancel(CHANNEL, NOTIFICATION)
            return alarm == null
        }

        /** Rings now instead of later, for an alarm Android may bring late. */
        fun ringNow(context: Context) {
            waiting(context)?.send()
        }

        private fun silence(context: Context) {
            ringtone?.stop()
            ringtone = null
            context.getSystemService(Vibrator::class.java).cancel()
        }

        /** The alarm the phone still waits with. */
        private fun waiting(context: Context): PendingIntent? =
            PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, TimerAlarm::class.java),
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )

        private fun isShowing(context: Context) =
            context.getSystemService(NotificationManager::class.java)
                .activeNotifications.any { it.tag == CHANNEL && it.id == NOTIFICATION }

        private fun ring(context: Context, timer: Intent) {
            // The numbers of flutter_ringtone_player; 0 is no sound.
            val (type, usage) = when (timer.getIntExtra("sound", 1)) {
                0 -> null to AudioAttributes.USAGE_ALARM
                2 -> RingtoneManager.TYPE_NOTIFICATION to AudioAttributes.USAGE_NOTIFICATION
                3 -> RingtoneManager.TYPE_RINGTONE to AudioAttributes.USAGE_NOTIFICATION_RINGTONE
                else -> RingtoneManager.TYPE_ALARM to AudioAttributes.USAGE_ALARM
            }
            if (type != null) {
                ringtone?.stop()
                ringtone = RingtoneManager
                    .getRingtone(context.applicationContext, RingtoneManager.getDefaultUri(type))
                    ?.apply {
                        audioAttributes = AudioAttributes.Builder()
                            .setUsage(usage)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                        if (Build.VERSION.SDK_INT >= 28) isLooping = false
                        play()
                    }
            }
            if (!timer.getBooleanExtra("vibrate", true)) return
            val vibrator = context.getSystemService(Vibrator::class.java)
            // An app that is away may only vibrate as an alarm.
            val asAlarm = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .build()
            @Suppress("DEPRECATION")
            if (Build.VERSION.SDK_INT >= 26) {
                vibrator.vibrate(VibrationEffect.createWaveform(PULSES, -1), asAlarm)
            } else {
                vibrator.vibrate(PULSES, -1, asAlarm)
            }
        }

        /** Says silently which timer it was. A touch opens the app, a swipe stops the sound. */
        private fun show(context: Context, timer: Intent) {
            val manager = context.getSystemService(NotificationManager::class.java)
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                // Making a channel that is there gives it the name of today's language.
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL,
                        timer.getStringExtra("channel"),
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply { setSound(null, null) },
                )
                Notification.Builder(context, CHANNEL)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH)
            }
            val open = PendingIntent.getActivity(
                context,
                0,
                context.packageManager.getLaunchIntentForPackage(context.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            manager.notify(
                CHANNEL,
                NOTIFICATION,
                builder
                    .setSmallIcon(R.mipmap.ic_launcher)
                    .setContentTitle(timer.getStringExtra("title"))
                    .setContentText(timer.getStringExtra("body"))
                    .setCategory(Notification.CATEGORY_ALARM)
                    .setContentIntent(open)
                    .setAutoCancel(true)
                    .build(),
            )
        }
    }
}
