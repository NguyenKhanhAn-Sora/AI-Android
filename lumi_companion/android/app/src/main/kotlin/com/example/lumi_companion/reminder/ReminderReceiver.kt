package com.example.lumi_companion.reminder

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteException
import android.util.Log

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(ReminderScheduler.EXTRA_ID, -1)
        if (id <= 0) {
            Log.w("LumiReminder", "Lời nhắc không có mã hợp lệ.")
            return
        }
        try {
            when (intent.action) {
                ReminderScheduler.ACTION_DUE -> ReminderScheduler.deliver(context, id)
                ReminderScheduler.ACTION_DONE -> ReminderScheduler.done(context, id)
                ReminderScheduler.ACTION_DISMISS -> ReminderScheduler.dismiss(context, id)
                ReminderScheduler.ACTION_SNOOZE -> ReminderScheduler.snooze(context, id)
                else -> Log.w("LumiReminder", "Không nhận dạng được thao tác lời nhắc.")
            }
        } catch (error: SecurityException) {
            reportReminderError(context, error)
        } catch (error: SQLiteException) {
            reportReminderError(context, error)
        } catch (error: IllegalStateException) {
            reportReminderError(context, error)
        } catch (error: IllegalArgumentException) {
            reportReminderError(context, error)
        }
    }
}

class ReminderRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action !in setOf(
                Intent.ACTION_BOOT_COMPLETED,
                Intent.ACTION_MY_PACKAGE_REPLACED,
                Intent.ACTION_TIME_CHANGED,
                Intent.ACTION_TIMEZONE_CHANGED,
                AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
            )
        ) return
        try {
            ReminderScheduler.restore(context,
                intent.action == Intent.ACTION_TIME_CHANGED || intent.action == Intent.ACTION_TIMEZONE_CHANGED)
        } catch (error: SecurityException) {
            reportReminderError(context, error)
        } catch (error: SQLiteException) {
            reportReminderError(context, error)
        } catch (error: IllegalStateException) {
            reportReminderError(context, error)
        }
    }
}

private fun reportReminderError(context: Context, error: Exception) {
    Log.e("LumiReminder", "Không thể xử lý lời nhắc.", error)
    ReminderScheduler.recordError(context, "Có lỗi khi xử lý lời nhắc. Kiểm tra quyền và thử lại.")
}
