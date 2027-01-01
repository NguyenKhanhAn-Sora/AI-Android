package com.example.lumi_companion

import android.Manifest
import android.app.Activity
import android.app.AlertDialog
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import com.example.lumi_companion.overlay.OverlayService
import com.example.lumi_companion.overlay.VoiceConversationService

class VoiceStartActivity : Activity() {
    private val handler = Handler(Looper.getMainLooper())
    private var waitingForService = false
    private val timeout = Runnable {
        if (waitingForService) {
            VoiceConversationService.onStartResult = null
            waitingForService = false
            stopService(Intent(this, VoiceConversationService::class.java))
            showErrorAndFinish("Không thể khởi động đối thoại. Vui lòng thử lại.")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        OverlayService.onVoicePromptVisibilityChanged?.invoke(false)
        if (VoiceConversationService.isRunning && !VoiceConversationService.isWakeActive) {
            showErrorAndFinish("Lumi đang trong phiên đối thoại.")
            return
        }
        AlertDialog.Builder(this)
            .setTitle("Đối thoại với Lumi")
            .setMessage(
                "Lumi sẽ nghe từng lượt sau khi cậu bắt đầu. Âm thanh có thể được gửi tới " +
                    "dịch vụ nhận dạng giọng nói; lời nói, hồ sơ và một phần lịch sử được " +
                    "gửi tới Gemini, có thể dùng hạn mức hoặc phát sinh phí. " +
                    if (VoiceConversationService.isWakeActive) {
                        "Nút Dừng trên màn hình kết thúc đối thoại; " +
                            "nút Tắt nghe câu gọi trong thông báo tắt micro."
                    } else {
                        "Cậu có thể dừng bằng nút Dừng trên màn hình hoặc thông báo."
                    },
            )
            .setNegativeButton("Hủy") { _, _ -> finish() }
            .setPositiveButton("Bắt đầu") { _, _ ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                    checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED
                ) {
                    requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 1)
                } else {
                    startVoiceService()
                }
            }
            .setOnCancelListener { finish() }
            .show()
    }

    @Deprecated("Deprecated in Android")
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 1) return
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) startVoiceService()
        else showErrorAndFinish("Cần quyền micro để đối thoại với Lumi.")
    }

    private fun startVoiceService() {
        if (waitingForService) return
        waitingForService = true
        VoiceConversationService.onStartResult = { error ->
            if (waitingForService) {
                waitingForService = false
                handler.removeCallbacks(timeout)
                if (error == null) finish() else showErrorAndFinish(error)
            }
        }
        handler.postDelayed(timeout, 25000)
        try {
            val intent = Intent(this, VoiceConversationService::class.java)
            if (VoiceConversationService.isWakeActive) {
                intent.action = VoiceConversationService.ACTION_START_MANUAL
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(intent)
            else startService(intent)
        } catch (error: SecurityException) {
            waitingForService = false
            handler.removeCallbacks(timeout)
            VoiceConversationService.onStartResult = null
            showErrorAndFinish("Android không cho phép mở micro lúc này.")
        } catch (error: IllegalStateException) {
            waitingForService = false
            handler.removeCallbacks(timeout)
            VoiceConversationService.onStartResult = null
            showErrorAndFinish("Không thể bắt đầu đối thoại khi ứng dụng ở nền.")
        }
    }

    private fun showErrorAndFinish(message: String) {
        Toast.makeText(this, message, Toast.LENGTH_LONG).show()
        finish()
    }

    override fun onDestroy() {
        handler.removeCallbacks(timeout)
        if (waitingForService) VoiceConversationService.onStartResult = null
        OverlayService.onVoicePromptVisibilityChanged?.invoke(true)
        super.onDestroy()
    }
}
