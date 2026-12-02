package app.wakelist.tv

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var launchAlarm: Map<String, Any>? = null
    private var multicastLock: WifiManager.MulticastLock? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleAlarmIntent(intent, deliverToDart = false)
        requestNotificationPermission()
    }

    /** Needed for the full-screen alarm notification fallback (Android 13+). */
    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(::onMethodCall)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleAlarmIntent(intent, deliverToDart = true)
    }

    override fun onDestroy() {
        releaseMulticastLock()
        channel?.setMethodCallHandler(null)
        super.onDestroy()
    }

    private fun handleAlarmIntent(intent: Intent?, deliverToDart: Boolean) {
        val alarmId = intent?.getStringExtra(AlarmScheduler.EXTRA_ALARM_ID) ?: return
        intent.removeExtra(AlarmScheduler.EXTRA_ALARM_ID)
        setAlarmWindowActive(true)
        val payload = mapOf<String, Any>("alarmId" to alarmId)
        if (deliverToDart && channel != null) {
            channel?.invokeMethod("onAlarmFired", payload)
        } else {
            // Dart is not running yet; it asks for it on startup.
            launchAlarm = payload
        }
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scheduleAlarm" -> {
                val alarmId = call.argument<String>("alarmId")
                val triggerAt = call.argument<Number>("triggerAtMillis")?.toLong()
                if (alarmId == null || triggerAt == null) {
                    result.error("bad_args", "alarmId and triggerAtMillis are required", null)
                } else {
                    AlarmScheduler.schedule(this, alarmId, triggerAt)
                    result.success(null)
                }
            }
            "cancelAlarm" -> {
                AlarmScheduler.cancel(this)
                result.success(null)
            }
            "consumeLaunchAlarm" -> {
                result.success(launchAlarm)
                launchAlarm = null
            }
            "setAlarmWindowActive" -> {
                setAlarmWindowActive(call.argument<Boolean>("active") == true)
                result.success(null)
            }
            "canScheduleExactAlarms" -> result.success(AlarmScheduler.canScheduleExactAlarms(this))
            "hasOverlayPermission" -> result.success(Settings.canDrawOverlays(this))
            "openOverlaySettings" -> result.success(openOverlaySettings())
            "acquireMulticastLock" -> {
                acquireMulticastLock()
                result.success(null)
            }
            "releaseMulticastLock" -> {
                releaseMulticastLock()
                result.success(null)
            }
            "deviceName" -> result.success(deviceName())
            "wakeDiagnostics" -> result.success(wakeDiagnostics())
            else -> result.notImplemented()
        }
    }

    /** Turns the screen on, shows above the lock screen and keeps it on while ringing. */
    private fun setAlarmWindowActive(active: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(active)
            setTurnScreenOn(active)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (active) window.addFlags(flags) else window.clearFlags(flags)
        }
        if (active) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            getSystemService(NotificationManager::class.java).cancel(AlarmReceiver.NOTIFICATION_ID)
        }
    }

    /** Everything that decides whether an alarm can wake this TV. */
    private fun wakeDiagnostics(): Map<String, Any?> {
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        val notifications = getSystemService(NotificationManager::class.java)
        val alarms = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val sdk = Build.VERSION.SDK_INT
        return mapOf(
            "sdkInt" to sdk,
            "device" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "overlay" to Settings.canDrawOverlays(this),
            "exactAlarms" to (sdk < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()),
            "notifications" to notifications.areNotificationsEnabled(),
            "fullScreenIntent" to (sdk < 34 || notifications.canUseFullScreenIntent()),
            "lowPowerStandby" to (sdk >= Build.VERSION_CODES.TIRAMISU && power.isLowPowerStandbyEnabled),
            "lowPowerStandbyExempt" to (sdk < 34 || power.isExemptFromLowPowerStandby),
            "nextAlarmAt" to alarms.nextAlarmClock?.triggerTime,
        )
    }

    private fun openOverlaySettings(): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")),
        )
        for (intent in intents) {
            try {
                startActivity(intent)
                return true
            } catch (_: ActivityNotFoundException) {
                // Many Android TV builds hide the overlay screen; try the next one.
            }
        }
        return false
    }

    private fun acquireMulticastLock() {
        if (multicastLock?.isHeld == true) return
        val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
        multicastLock = wifi.createMulticastLock("wakelist:discovery").apply {
            setReferenceCounted(false)
            acquire()
        }
    }

    private fun releaseMulticastLock() {
        multicastLock?.takeIf { it.isHeld }?.release()
        multicastLock = null
    }

    private fun deviceName(): String {
        val name = Settings.Global.getString(contentResolver, Settings.Global.DEVICE_NAME)
        return if (name.isNullOrBlank()) Build.MODEL else name
    }

    companion object {
        private const val CHANNEL = "app.wakelist.tv/platform"
    }
}
