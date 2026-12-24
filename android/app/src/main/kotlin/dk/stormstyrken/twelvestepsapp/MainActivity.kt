package dk.stormstyrken.twelvestepsapp

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The other end is lib/morning_ritual/services/timer_alarm.dart.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dk.stormstyrken.twelvestepsapp/timer_alarm",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "set" -> {
                    val timer = Intent()
                        .putExtra("at", call.argument<Number>("at")!!.toLong())
                        .putExtra("sound", call.argument<Int>("sound")!!)
                        .putExtra("vibrate", call.argument<Boolean>("vibrate")!!)
                        .putExtra("title", call.argument<String>("title"))
                        .putExtra("body", call.argument<String>("body"))
                        .putExtra("channel", call.argument<String>("channel"))
                    TimerAlarm.set(applicationContext, timer)
                    result.success(null)
                }
                "ringNow" -> {
                    TimerAlarm.ringNow(applicationContext)
                    result.success(null)
                }
                "takeBack" -> result.success(TimerAlarm.takeBack(applicationContext))
                else -> result.notImplemented()
            }
        }
    }
}
