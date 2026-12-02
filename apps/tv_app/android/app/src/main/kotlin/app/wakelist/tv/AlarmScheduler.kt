package app.wakelist.tv

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Schedules the single next alarm with AlarmManager.setAlarmClock(), which is
 * exact, survives Doze and shows the alarm icon. The Dart AlarmEngine always
 * schedules only the next alarm; it reschedules after every ring or change.
 */
object AlarmScheduler {
    const val ACTION_FIRE = "app.wakelist.tv.ACTION_ALARM_FIRE"
    const val EXTRA_ALARM_ID = "app.wakelist.tv.extra.ALARM_ID"
    const val EXTRA_TRIGGER_AT = "app.wakelist.tv.extra.TRIGGER_AT"

    private const val PREFS = "wakelist_alarm_scheduler"
    private const val KEY_ALARM_ID = "alarm_id"
    private const val KEY_TRIGGER_AT = "trigger_at"
    private const val REQUEST_FIRE = 4100
    private const val REQUEST_SHOW = 4101

    fun schedule(context: Context, alarmId: String, triggerAtMillis: Long) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY_ALARM_ID, alarmId)
            .putLong(KEY_TRIGGER_AT, triggerAtMillis)
            .apply()
        setAlarm(context, alarmId, triggerAtMillis)
    }

    fun cancel(context: Context) {
        alarmManager(context).cancel(firePendingIntent(context, null, 0L))
        clearPersisted(context)
    }

    fun clearPersisted(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().clear().apply()
    }

    /** Re-arms the persisted alarm after a reboot or an app update. */
    fun restore(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val alarmId = prefs.getString(KEY_ALARM_ID, null) ?: return
        val triggerAt = prefs.getLong(KEY_TRIGGER_AT, 0L)
        // If the TV was off when the alarm was due, ring right away
        // (within 10 minutes) rather than silently skipping it.
        val earliest = System.currentTimeMillis() - 10 * 60 * 1000L
        if (triggerAt < earliest) {
            clearPersisted(context)
            return
        }
        setAlarm(context, alarmId, maxOf(triggerAt, System.currentTimeMillis() + 1000L))
    }

    fun canScheduleExactAlarms(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager(context).canScheduleExactAlarms()

    private fun setAlarm(context: Context, alarmId: String, triggerAtMillis: Long) {
        val manager = alarmManager(context)
        val operation = firePendingIntent(context, alarmId, triggerAtMillis)
        val showIntent = PendingIntent.getActivity(
            context,
            REQUEST_SHOW,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        try {
            if (canScheduleExactAlarms(context)) {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent), operation)
            } else {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, operation)
            }
        } catch (_: SecurityException) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, operation)
        }
    }

    private fun firePendingIntent(context: Context, alarmId: String?, triggerAt: Long): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).setAction(ACTION_FIRE)
        if (alarmId != null) {
            intent.putExtra(EXTRA_ALARM_ID, alarmId).putExtra(EXTRA_TRIGGER_AT, triggerAt)
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_FIRE,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun alarmManager(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
}
