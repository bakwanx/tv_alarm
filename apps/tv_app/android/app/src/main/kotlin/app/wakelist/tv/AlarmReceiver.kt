package app.wakelist.tv

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.os.PowerManager
import android.provider.Settings
import android.util.Log

/**
 * Runs when an alarm is due, even if the app process was dead and the TV was
 * in standby. Two independent ways of getting the alarm on screen:
 *  1. Start MainActivity directly (allowed with "Display over other apps").
 *  2. Post a full-screen alarm notification, the standard Android alarm-clock
 *     mechanism, which launches the activity even without that permission.
 * MainActivity itself turns the screen on (setTurnScreenOn) once it starts.
 */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != AlarmScheduler.ACTION_FIRE) return
        val alarmId = intent.getStringExtra(AlarmScheduler.EXTRA_ALARM_ID) ?: return
        AlarmScheduler.clearPersisted(context)
        Log.i(TAG, "Alarm $alarmId due; waking the device")

        wakeScreen(context)

        val launch = alarmActivityIntent(context, alarmId)
        if (Settings.canDrawOverlays(context)) {
            try {
                context.startActivity(launch)
            } catch (e: Exception) {
                Log.w(TAG, "Direct launch refused", e)
            }
        }
        postFullScreenNotification(context, launch)
    }

    @Suppress("DEPRECATION")
    private fun wakeScreen(context: Context) {
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        // Ignored under Low Power Standby or without TURN_SCREEN_ON; the
        // activity's setTurnScreenOn() is the second line of defence.
        power.newWakeLock(
            PowerManager.FULL_WAKE_LOCK or
                PowerManager.ACQUIRE_CAUSES_WAKEUP or
                PowerManager.ON_AFTER_RELEASE,
            "wakelist:alarm",
        ).acquire(60_000L)
    }

    private fun postFullScreenNotification(context: Context, launch: Intent) {
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Alarms", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Shows the alarm when it rings"
                setSound(null, null as AudioAttributes?)
                setBypassDnd(true)
            },
        )
        val contentIntent = PendingIntent.getActivity(
            context,
            REQUEST_NOTIFICATION,
            launch,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Wakelist")
            .setContentText("Alarm is ringing")
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(contentIntent)
            .setFullScreenIntent(contentIntent, true)
            .setOngoing(true)
            .build()
        try {
            manager.notify(NOTIFICATION_ID, notification)
        } catch (e: SecurityException) {
            Log.w(TAG, "Notification permission missing", e)
        }
    }

    companion object {
        private const val TAG = "WakelistAlarm"
        private const val CHANNEL_ID = "wakelist_alarm"
        private const val REQUEST_NOTIFICATION = 4102
        const val NOTIFICATION_ID = 4200

        fun alarmActivityIntent(context: Context, alarmId: String): Intent =
            Intent(context, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
                putExtra(AlarmScheduler.EXTRA_ALARM_ID, alarmId)
            }
    }
}
