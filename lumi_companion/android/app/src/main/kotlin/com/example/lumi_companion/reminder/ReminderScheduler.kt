package com.example.lumi_companion.reminder

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.example.lumi_companion.MainActivity
import com.example.lumi_companion.R
import java.time.Instant
import java.time.ZoneId

internal class ReminderPermissionException(message: String) : IllegalStateException(message)
internal class ReminderNotificationUpdateException(cause: RuntimeException) :
    IllegalStateException("Đã lưu nội dung, nhưng không cập nhật được thông báo đang hiển thị.", cause)

internal object ReminderScheduler {
    private const val TAG = "LumiReminder"
    private const val PREFERENCES = "lumi_reminder_settings"
    private const val NORMAL_CHANNEL = "lumi_reminders"
    private const val QUIET_CHANNEL = "lumi_reminders_quiet"
    private const val NOTIFICATION_TAG = "lumi-reminder"
    const val ACTION_DUE = "com.example.lumi_companion.REMINDER_DUE"
    const val ACTION_DONE = "com.example.lumi_companion.REMINDER_DONE"
    const val ACTION_DISMISS = "com.example.lumi_companion.REMINDER_DISMISS"
    const val ACTION_SNOOZE = "com.example.lumi_companion.REMINDER_SNOOZE"
    const val EXTRA_ID = "reminder_id"

    private inline fun <T> withStore(context: Context, block: (ReminderStore) -> T): T {
        val store = ReminderStore(context.applicationContext)
        try {
            return block(store)
        } finally {
            store.close()
        }
    }

    private fun alarms(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    fun canSchedule(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms(context).canScheduleExactAlarms()

    fun isQuiet(context: Context): Boolean =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).getBoolean("quiet", false)

    fun setQuiet(context: Context, quiet: Boolean) {
        check(context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit().putBoolean("quiet", quiet).commit()) { "Không thể lưu chế độ yên lặng." }
    }

    private fun channelId(context: Context) = if (isQuiet(context)) QUIET_CHANNEL else NORMAL_CHANNEL

    private fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val normal = NotificationChannel(
            NORMAL_CHANNEL, "Lời nhắc Lumi", NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Thông báo nhắc việc có âm thanh"
            setSound(
                Settings.System.DEFAULT_NOTIFICATION_URI,
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build(),
            )
            enableVibration(false)
        }
        val quiet = NotificationChannel(
            QUIET_CHANNEL, "Lời nhắc Lumi yên lặng", NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Thông báo nhắc việc không âm thanh hoặc cửa sổ nổi"
            setSound(null, null)
            enableVibration(false)
        }
        manager.createNotificationChannels(listOf(normal, quiet))
    }

    fun notificationsAllowed(context: Context): Boolean {
        ensureChannels(context)
        val manager = NotificationManagerCompat.from(context)
        return manager.areNotificationsEnabled() &&
            (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                manager.getNotificationChannel(channelId(context))?.importance != NotificationManager.IMPORTANCE_NONE)
    }

    fun status(context: Context): Map<String, Any> {
        val pending = withStore(context) { it.pending() }
        return mapOf(
            "quiet" to isQuiet(context),
            "exact" to canSchedule(context),
            "notifications" to notificationsAllowed(context),
            "pending" to pending.count { it.state == "scheduled" },
            "due" to pending.count { it.state == "due" },
            "error" to (context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .getString("error", "") ?: ""),
        )
    }

    fun list(context: Context): List<Map<String, Any>> =
        withStore(context) { store ->
            store.all().map { reminder ->
                mapOf(
                    "id" to reminder.id,
                    "content" to reminder.content,
                    "triggerAt" to reminder.triggerAt,
                    "state" to reminder.state,
                    "days" to parseDays(reminder.days),
                    "parentId" to (reminder.parentId ?: 0),
                )
            }
        }

    fun delete(context: Context, id: Int) {
        require(id > 0) { "Mã lời nhắc không hợp lệ." }
        val ids = withStore(context) { store ->
            val ids = store.all().filter { it.id == id || it.parentId == id }.map { it.id }
            store.transaction { ids.forEach { store.delete(it) } }
            ids
        }
        ids.forEach {
            alarms(context).cancel(broadcast(context, it, ACTION_DUE))
            NotificationManagerCompat.from(context).cancel(NOTIFICATION_TAG, it)
        }
    }

    private fun parseDays(days: String): List<Int> =
        if (days.isEmpty()) emptyList() else days.split(",").map { it.toInt() }

    private fun validateDays(days: List<Int>) {
        require(days.all { it in 1..7 } && days.distinct().size == days.size) {
            "Ngày lặp không hợp lệ."
        }
    }

    private fun nextOccurrence(days: List<Int>, hour: Int, minute: Int, after: Long): Long {
        val zone = ZoneId.systemDefault()
        val today = Instant.ofEpochMilli(after).atZone(zone).toLocalDate()
        for (offset in 0L..14L) {
            val date = today.plusDays(offset)
            if (date.dayOfWeek.value !in days) continue
            val local = date.atTime(hour, minute)
            val offsets = zone.rules.getValidOffsets(local)
            if (offsets.isEmpty()) continue
            val candidate = local.atOffset(offsets.first()).toInstant().toEpochMilli()
            if (candidate > after) return candidate
        }
        throw IllegalStateException("Không tìm được thời gian nhắc tiếp theo.")
    }

    private fun requirePermissions(context: Context) {
        if (!notificationsAllowed(context)) {
            throw ReminderPermissionException("Cần bật thông báo nhắc việc trong ứng dụng Lumi.")
        }
        if (!canSchedule(context)) {
            throw ReminderPermissionException("Cần cấp quyền nhắc đúng giờ trong ứng dụng Lumi.")
        }
    }

    private fun broadcast(context: Context, id: Int, action: String): PendingIntent =
        PendingIntent.getBroadcast(
            context, id,
            Intent(context, ReminderReceiver::class.java).setAction(action).putExtra(EXTRA_ID, id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun scheduleAlarm(context: Context, id: Int, triggerAt: Long) {
        val operation = broadcast(context, id, ACTION_DUE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarms(context).setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, operation)
        } else {
            alarms(context).setExact(AlarmManager.RTC_WAKEUP, triggerAt, operation)
        }
    }

    private fun validateContent(content: String) {
        require(content.isNotBlank() && content.length <= 120 && !content.contains('\n')) {
            "Nội dung lời nhắc không hợp lệ."
        }
    }

    fun create(context: Context, content: String, triggerAt: Long, days: List<Int> = emptyList()) {
        validateContent(content)
        require(triggerAt > System.currentTimeMillis() + 60000) {
            "Giờ nhắc đã quá gần hoặc đã qua."
        }
        validateDays(days)
        if (days.isNotEmpty()) {
            val local = Instant.ofEpochMilli(triggerAt).atZone(ZoneId.systemDefault())
            require(local.dayOfWeek.value in days && local.second == 0 && local.nano == 0) {
                "Thời gian không khớp lịch lặp."
            }
        }
        requirePermissions(context)
        withStore(context) { store ->
            var id: Int? = null
            try {
                store.transaction {
                    id = store.insert(content, triggerAt, days)
                    scheduleAlarm(context, id!!, triggerAt)
                }
            } catch (error: RuntimeException) {
                id?.let { alarms(context).cancel(broadcast(context, it, ACTION_DUE)) }
                throw error
            }
        }
        clearError(context)
    }

    fun deliver(context: Context, id: Int) {
        val recurring = withStore(context) { it.find(id) }
        if (recurring != null && recurring.days.isNotEmpty() &&
            recurring.state == "scheduled" && recurring.triggerAt <= System.currentTimeMillis()) {
            if (!canSchedule(context)) {
                recordError(context, "Cần cấp lại quyền nhắc đúng giờ.")
                return
            }
            val days = parseDays(recurring.days)
            val next = nextOccurrence(days, checkNotNull(recurring.hour), checkNotNull(recurring.minute), System.currentTimeMillis())
            val child = withStore(context) { store ->
                store.transaction {
                    store.update(id, "scheduled", next)
                    val occurrence = store.insert(recurring.content, recurring.triggerAt, parentId = id)
                    store.update(occurrence, "due")
                    scheduleAlarm(context, id, next)
                    occurrence
                }
            }
            deliver(context, child)
            return
        }
        val reminder = withStore(context) { store ->
            val current = store.find(id) ?: return@withStore null
            if (current.state != "scheduled" && current.state != "due") return@withStore null
            if (current.triggerAt > System.currentTimeMillis()) {
                if (canSchedule(context)) scheduleAlarm(context, id, current.triggerAt)
                else recordError(context, "Cần cấp lại quyền nhắc đúng giờ.")
                return@withStore null
            }

            store.update(id, "due")
            current
        } ?: return
        if (!notificationsAllowed(context)) {
            recordError(context, "Có lời nhắc chưa hiển thị. Hãy bật thông báo Lumi.")
            return
        }
        showNotification(context, reminder)
        withStore(context) { it.update(id, "delivered") }
    }

    fun editContent(context: Context, id: Int, content: String) {
        require(id > 0) { "Mã lời nhắc không hợp lệ." }
        validateContent(content)
        val reminder = withStore(context) { store ->
            val current = checkNotNull(store.find(id)) { "Không tìm thấy lời nhắc." }
            require(current.parentId == null) { "Không thể sửa riêng một lượt nhắc lặp." }
            store.updateContent(id, content)
            current
        }
        try {
            if (reminder.state == "delivered" && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val active = manager.activeNotifications.firstOrNull {
                    it.tag == NOTIFICATION_TAG && it.id == id
                }
                if (active != null && NotificationManagerCompat.from(context).areNotificationsEnabled()) {
                    val channel = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        active.notification.channelId
                    } else {
                        channelId(context)
                    }
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                        manager.getNotificationChannel(channel)?.importance != NotificationManager.IMPORTANCE_NONE) {
                        val oldText = active.notification.extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
                        val prefix = "${reminder.content}\n"
                        val error = oldText?.takeIf { it.startsWith(prefix) }?.substring(prefix.length)
                        showNotification(
                            context, reminder.copy(content = content),
                            error = error, onlyAlertOnce = true, channel = channel,
                        )
                    }
                }
            }
        } catch (error: SecurityException) {
            throw ReminderNotificationUpdateException(error)
        } catch (error: IllegalStateException) {
            throw ReminderNotificationUpdateException(error)
        }
    }

    fun edit(context: Context, id: Int, content: String, triggerAt: Long, days: List<Int>) {
        require(id > 0 && triggerAt > System.currentTimeMillis() + 60000) {
            "Giờ nhắc đã quá gần hoặc không hợp lệ."
        }
        validateContent(content)
        validateDays(days)
        requirePermissions(context)
        val local = Instant.ofEpochMilli(triggerAt).atZone(ZoneId.systemDefault())
        require(days.isEmpty() || (local.dayOfWeek.value in days && local.second == 0 && local.nano == 0)) {
            "Thời gian không khớp lịch lặp."
        }
        withStore(context) { store ->
            val old = checkNotNull(store.find(id)) { "Không tìm thấy lời nhắc." }
            require(old.parentId == null) { "Không thể sửa riêng một lượt nhắc lặp." }
            var newId: Int? = null
            try {
                store.transaction {
                    newId = store.insert(content, triggerAt, days)
                    store.reparentChildren(id, newId!!)
                    store.delete(id)
                    scheduleAlarm(context, newId!!, triggerAt)
                }
            } catch (error: RuntimeException) {
                newId?.let { alarms(context).cancel(broadcast(context, it, ACTION_DUE)) }
                throw error
            }
        }
        alarms(context).cancel(broadcast(context, id, ACTION_DUE))
        NotificationManagerCompat.from(context).cancel(NOTIFICATION_TAG, id)
    }

    fun done(context: Context, id: Int) {
        withStore(context) { it.delete(id) }
        NotificationManagerCompat.from(context).cancel(NOTIFICATION_TAG, id)
    }

    fun dismiss(context: Context, id: Int) {
        withStore(context) { store ->
            if (store.find(id)?.state == "delivered") store.update(id, "due")
        }
    }

    fun snooze(context: Context, id: Int) {
        val reminder = withStore(context) { it.find(id) } ?: return
        if (reminder.state != "delivered") return
        try {
            requirePermissions(context)
            val triggerAt = System.currentTimeMillis() + 10 * 60 * 1000L
            withStore(context) { store ->
                try {
                    store.transaction {
                        store.update(id, "scheduled", triggerAt)
                        scheduleAlarm(context, id, triggerAt)
                    }
                } catch (error: RuntimeException) {
                    alarms(context).cancel(broadcast(context, id, ACTION_DUE))
                    throw error
                }
            }
            NotificationManagerCompat.from(context).cancel(NOTIFICATION_TAG, id)
            clearError(context)
        } catch (error: ReminderPermissionException) {
            recordError(context, error.message ?: "Không thể nhắc lại.")
            if (notificationsAllowed(context)) {
                showNotification(context, reminder, error.message)
            }
        }
    }

    fun restore(context: Context, recalculate: Boolean = false) {
        if (recalculate && canSchedule(context)) {
            withStore(context) { store ->
                store.all().filter { it.days.isNotEmpty() && it.state == "scheduled" }.forEach { reminder ->
                    val next = nextOccurrence(parseDays(reminder.days), checkNotNull(reminder.hour),
                        checkNotNull(reminder.minute), System.currentTimeMillis())
                    store.transaction {
                        store.update(reminder.id, "scheduled", next)
                        scheduleAlarm(context, reminder.id, next)
                    }
                }
            }
        }
        val pending = withStore(context) { it.pending() }
        for (reminder in pending) {
            if (reminder.triggerAt <= System.currentTimeMillis() || reminder.state == "due") {
                deliver(context, reminder.id)
            } else if (canSchedule(context)) {
                scheduleAlarm(context, reminder.id, reminder.triggerAt)
            }
        }
        if (canSchedule(context) && notificationsAllowed(context) &&
            withStore(context) { store -> store.pending().none { it.state == "due" } }
        ) {
            clearError(context)
        }
    }

    private fun showNotification(
        context: Context, reminder: Reminder, error: String? = null, onlyAlertOnce: Boolean = false,
        channel: String = channelId(context),
    ) {
        ensureChannels(context)
        val quiet = channel == QUIET_CHANNEL
        val open = PendingIntent.getActivity(
            context, reminder.id, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val public = NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.mipmap.ic_notification)
            .setContentTitle("Lumi nhắc việc")
            .setContentText("Mở Lumi để xem nội dung.")
            .build()
        val text = if (error == null) reminder.content else "${reminder.content}\n$error"
        val builder = NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.mipmap.ic_notification)
            .setContentTitle("Lumi nhắc cậu")
            .setContentText(text)
            .setOnlyAlertOnce(onlyAlertOnce)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setContentIntent(open)
            .setDeleteIntent(broadcast(context, reminder.id, ACTION_DISMISS))
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPublicVersion(public)
            .setAutoCancel(false)
            .addAction(0, "Đã xong", broadcast(context, reminder.id, ACTION_DONE))
            .addAction(0, "Nhắc lại 10 phút", broadcast(context, reminder.id, ACTION_SNOOZE))
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            if (quiet) builder.setPriority(NotificationCompat.PRIORITY_LOW)
            else builder.setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(NotificationCompat.DEFAULT_SOUND)
        }
        val notification = builder.build()
        NotificationManagerCompat.from(context).notify(NOTIFICATION_TAG, reminder.id, notification)
    }

    fun recordError(context: Context, message: String) {
        if (!context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit().putString("error", message).commit()) {
            Log.e(TAG, "Không thể lưu trạng thái lỗi nhắc việc.")
        }
    }

    private fun clearError(context: Context) {
        if (!context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit().remove("error").commit()) {
            Log.e(TAG, "Không thể cập nhật trạng thái nhắc việc.")
        }
    }

    fun notificationSettingsIntent(context: Context): Intent =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            NotificationManagerCompat.from(context).areNotificationsEnabled()) {
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                .putExtra(Settings.EXTRA_CHANNEL_ID, channelId(context))
        } else {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        }
}
