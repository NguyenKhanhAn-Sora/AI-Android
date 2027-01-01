package com.example.lumi_companion

import android.content.Intent
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.Manifest
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.example.lumi_companion.overlay.OverlayService

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.lumi_companion/overlay"
    private val PERMISSION_REQUEST_CODE = 2000

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startOverlay" -> {
                        if (canDrawOverlay()) {
                            startOverlayService()
                            result.success(true)
                        } else {
                            result.error("PERMISSION_DENIED", "Overlay permission not granted", null)
                        }
                    }
                    "stopOverlay" -> {
                        stopOverlayService()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startOverlayService() {
        val intent = Intent(this, OverlayService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopOverlayService() {
        val intent = Intent(this, OverlayService::class.java)
        stopService(intent)
    }

    private fun canDrawOverlay(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            android.provider.Settings.canDrawOverlays(this)
        } else {
            true
        }
    }
}

