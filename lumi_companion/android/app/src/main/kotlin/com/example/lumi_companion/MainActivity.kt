package com.example.lumi_companion

import android.content.Intent
import android.Manifest
import android.content.ActivityNotFoundException
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteException
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import com.example.lumi_companion.overlay.OverlayService
import com.example.lumi_companion.overlay.VoiceConversationService
import com.example.lumi_companion.reminder.ReminderScheduler
import com.example.lumi_companion.reminder.ReminderPermissionException
import com.example.lumi_companion.reminder.ReminderNotificationUpdateException
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodCall

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.lumi_companion/overlay"
    private val handler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.lumi_companion/speech_input")
            .setMethodCallHandler { call, result ->
                if (call.method == "recognize") SpeechInput.start(this, flutterEngine, result)
                else result.notImplemented()
            }
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        OverlayService.onStateChanged = { active ->
            channel.invokeMethod("overlayStateChanged", active)
        }
        VoiceConversationService.onWakeStateChanged = { active ->
            channel.invokeMethod("wakeStateChanged", active)
        }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isOverlayActive" -> result.success(OverlayService.isRunning)
                "startOverlay" -> startOverlay(result)
                "stopOverlay" -> {
                    stopService(Intent(this, OverlayService::class.java))
                    result.success(true)
                }
                "isWakeActive" -> result.success(VoiceConversationService.isWakeActive)
                "startWake" -> startWake(result)
                "stopWake" -> {
                    if (VoiceConversationService.isWakeActive) {
                        stopService(Intent(this, VoiceConversationService::class.java))
                    }
                    result.success(true)
                }
                "getReminderStatus", "setReminderQuiet", "openReminderExactSettings",
                "openReminderNotificationSettings", "listReminders",
                "deleteReminder", "editReminder", "createReminder" -> handleReminderCall(call, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun handleReminderCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getReminderStatus" -> {
                    ReminderScheduler.restore(this)
                    result.success(ReminderScheduler.status(this))
                }
                "setReminderQuiet" -> {
                    val quiet = call.arguments as? Boolean
                    if (quiet == null) {
                        result.error("REMINDER_INVALID", "Trạng thái yên lặng không hợp lệ.", null)
                        return
                    }
                    ReminderScheduler.setQuiet(this, quiet)
                    ReminderScheduler.restore(this)
                    result.success(null)
                }
                "listReminders" -> result.success(ReminderScheduler.list(this))
                "createReminder" -> {
                    val args = call.arguments as? Map<*, *>
                    val content = args?.get("content") as? String
                    val triggerAt = (args?.get("triggerAt") as? Number)?.toLong()
                    val days = args?.get("days") as? List<*>
                    if (content == null || triggerAt == null || days == null || days.any { it !is Int }) {
                        result.error("REMINDER_INVALID", "Nội dung hoặc thời gian lời nhắc không hợp lệ.", null)
                        return
                    }
                    ReminderScheduler.create(this, content, triggerAt, days.filterIsInstance<Int>())
                    result.success(null)
                }
                "deleteReminder" -> {
                    val id = call.arguments as? Int
                    if (id == null || id <= 0) {
                        result.error("REMINDER_INVALID", "Mã lời nhắc không hợp lệ.", null)
                        return
                    }
                    ReminderScheduler.delete(this, id)
                    result.success(null)
                }
                "editReminder" -> {
                    val args = call.arguments as? Map<*, *>
                    val id = args?.get("id") as? Int
                    val content = args?.get("content") as? String
                    val scheduleChanged = args?.get("scheduleChanged") as? Boolean
                    if (id == null || content == null || scheduleChanged == null) {
                        result.error("REMINDER_INVALID", "Nội dung lời nhắc không hợp lệ.", null)
                        return
                    }
                    if (scheduleChanged) {
                        val triggerAt = (args["triggerAt"] as? Number)?.toLong()
                        val days = args["days"] as? List<*>
                        if (triggerAt == null || days == null || days.any { it !is Int }) {
                            result.error("REMINDER_INVALID", "Thời gian nhắc không hợp lệ.", null)
                            return
                        }
                        ReminderScheduler.edit(this, id, content, triggerAt, days.filterIsInstance<Int>())
                    } else {
                        ReminderScheduler.editContent(this, id, content)
                    }
                    result.success(null)
                }
                "openReminderExactSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !ReminderScheduler.canSchedule(this)) {
                        startActivity(
                            Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                                .setData(Uri.parse("package:$packageName")),
                        )
                    }
                    result.success(null)
                }
                "openReminderNotificationSettings" -> {
                    startActivity(ReminderScheduler.notificationSettingsIntent(this))
                    result.success(null)
                }
            }
        } catch (error: ActivityNotFoundException) {
            result.error("REMINDER_SETTINGS", "Không tìm thấy màn hình cài đặt quyền.", null)
        } catch (error: SecurityException) {
            Log.e("LumiReminder", "Không thể mở cài đặt hoặc khôi phục lời nhắc.", error)
            result.error("REMINDER_PERMISSION", "Không thể truy cập quyền nhắc việc.", null)
        } catch (error: SQLiteException) {
            Log.e("LumiReminder", "Không thể truy cập dữ liệu lời nhắc.", error)
            result.error("REMINDER_STORAGE", "Không thể truy cập dữ liệu lời nhắc trên điện thoại.", null)
        } catch (error: ReminderPermissionException) {
            result.error("REMINDER_PERMISSION", error.message, null)
        } catch (error: ReminderNotificationUpdateException) {
            Log.e("LumiReminder", "Đã lưu nội dung nhưng không cập nhật được thông báo.", error)
            result.error("REMINDER_NOTIFICATION_UPDATE", error.message, null)
        } catch (error: IllegalStateException) {
            Log.e("LumiReminder", "Không thể cập nhật lời nhắc.", error)
            result.error("REMINDER_FAILED", "Không thể cập nhật nhắc việc.", null)
        } catch (error: IllegalArgumentException) {
            Log.e("LumiReminder", "Yêu cầu nhắc việc không hợp lệ.", error)
            result.error("REMINDER_INVALID", "Yêu cầu nhắc việc không hợp lệ.", null)
        }
    }

    private fun startWake(result: MethodChannel.Result) {
        if (!OverlayService.isRunning || !Settings.canDrawOverlays(this)) {
            result.error("OVERLAY_REQUIRED", "Hãy bật Lumi nổi trước.", null)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED
        ) {
            result.error("MIC_REQUIRED", "Cần cấp quyền micro để nghe câu gọi.", null)
            return
        }
        val notifications = NotificationManagerCompat.from(this)
        if (!notifications.areNotificationsEnabled() ||
            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                notifications.getNotificationChannel("lumi_voice_conversation")?.importance ==
                    android.app.NotificationManager.IMPORTANCE_NONE)
        ) {
            result.error("NOTIFICATION_REQUIRED", "Hãy bật thông báo Lumi để có nút dừng micro.", null)
            return
        }
        if (VoiceConversationService.isRunning || VoiceConversationService.onStartResult != null) {
            result.error("VOICE_BUSY", "Hãy dừng phiên đối thoại hiện tại trước.", null)
            return
        }
        var completed = false
        lateinit var timeout: Runnable
        val finish: (String?) -> Unit = { error ->
            if (!completed) {
                completed = true
                handler.removeCallbacks(timeout)
                VoiceConversationService.onStartResult = null
                if (error == null) result.success(true)
                else result.error("WAKE_START_FAILED", error, null)
            }
        }
        timeout = Runnable {
            stopService(Intent(this, VoiceConversationService::class.java))
            finish("Không thể khởi động chế độ nghe câu gọi.")
        }
        VoiceConversationService.onStartResult = finish
        handler.postDelayed(timeout, 30000)
        try {
            val intent = Intent(this, VoiceConversationService::class.java)
                .setAction(VoiceConversationService.ACTION_START_WAKE)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(intent)
            else startService(intent)
        } catch (error: SecurityException) {
            finish("Android không cho phép mở micro lúc này.")
        } catch (error: IllegalStateException) {
            finish("Không thể bật micro khi ứng dụng ở nền.")
        }
    }

    private fun startOverlay(result: MethodChannel.Result) {
        if (!Settings.canDrawOverlays(this)) {
            result.error("PERMISSION_DENIED", "Chưa được cấp quyền hiển thị trên ứng dụng khác.", null)
            return
        }
        if (OverlayService.isRunning) {
            result.success(true)
            return
        }
        if (OverlayService.onStartResult != null) {
            result.error("START_IN_PROGRESS", "Lumi đang được bật, vui lòng đợi.", null)
            return
        }

        var completed = false
        lateinit var timeout: Runnable
        val finish: (String?) -> Unit = { error ->
            if (!completed) {
                completed = true
                handler.removeCallbacks(timeout)
                OverlayService.onStartResult = null
                if (error == null) result.success(true)
                else result.error("OVERLAY_START_FAILED", error, null)
            }
        }
        timeout = Runnable {
            stopService(Intent(this, OverlayService::class.java))
            finish("Không nhận được xác nhận hiển thị Lumi. Vui lòng thử lại.")
        }
        OverlayService.onStartResult = finish
        handler.postDelayed(timeout, 10000)
        try {
            val intent = Intent(this, OverlayService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (error: Exception) {
            finish(error.message ?: "Không thể khởi động Lumi.")
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        SpeechInput.cancel(flutterEngine)
        OverlayService.onStateChanged = null
        VoiceConversationService.onWakeStateChanged = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
