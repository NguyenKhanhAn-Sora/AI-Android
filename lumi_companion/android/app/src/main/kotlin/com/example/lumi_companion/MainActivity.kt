package com.example.lumi_companion

import android.content.Intent
import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import com.example.lumi_companion.overlay.OverlayService
import com.example.lumi_companion.overlay.VoiceConversationService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
                else -> result.notImplemented()
            }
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
