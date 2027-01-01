package com.example.lumi_companion

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.speech.RecognizerIntent
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

object SpeechInput {
    private data class Request(
        val id: String,
        val owner: Any,
        val result: MethodChannel.Result,
        val onFinished: () -> Unit,
    )

    private var request: Request? = null

    fun isActive(owner: Any): Boolean = request?.owner === owner

    fun isRequestActive(id: String): Boolean = request?.id == id

    fun start(context: Context, owner: Any, result: MethodChannel.Result, onFinished: () -> Unit = {}) {
        if (request != null) {
            result.error("SPEECH_BUSY", "Đang có một lần nhận giọng nói khác.", null)
            return
        }
        val id = UUID.randomUUID().toString()
        request = Request(id, owner, result, onFinished)
        val intent = Intent(context, SpeechInputActivity::class.java).putExtra("requestId", id)
        if (context !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (error: ActivityNotFoundException) {
            finish(id, error = "Không thể mở chức năng nhận giọng nói.")
        } catch (error: SecurityException) {
            finish(id, error = "Android không cho phép mở chức năng nhận giọng nói.")
        }
    }

    fun finish(id: String, text: String? = null, error: String? = null) {
        val current = request?.takeIf { it.id == id } ?: return
        request = null
        current.onFinished()
        if (error == null) current.result.success(text)
        else current.result.error("SPEECH_ERROR", error, null)
    }

    fun cancel(owner: Any) {
        val current = request?.takeIf { it.owner === owner } ?: return
        finish(current.id, error = "Đã dừng nhận giọng nói vì cửa sổ chat đóng.")
    }
}

class SpeechInputActivity : Activity() {
    private var requestId: String? = null
    private var completed = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestId = intent.getStringExtra("requestId")
        val id = requestId
        if (id == null || !SpeechInput.isRequestActive(id)) {
            finish()
            return
        }
        if (savedInstanceState != null) return
        val speechIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "vi-VN")
            putExtra(RecognizerIntent.EXTRA_PROMPT, "Nói với Lumi")
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(speechIntent, 1)
        } catch (error: ActivityNotFoundException) {
            complete(error = "Không tìm thấy ứng dụng nhận dạng giọng nói trên điện thoại.")
        } catch (error: SecurityException) {
            complete(error = "Không được phép mở ứng dụng nhận dạng giọng nói.")
        }
    }

    @Deprecated("Deprecated in Android")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 1) return
        when (resultCode) {
            RESULT_OK -> {
                val text = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
                if (text.isNullOrBlank()) complete(error = "Không nhận được nội dung giọng nói.")
                else complete(text = text)
            }
            RESULT_CANCELED -> complete()
            else -> complete(error = "Không thể nhận dạng giọng nói (mã $resultCode).")
        }
    }

    private fun complete(text: String? = null, error: String? = null) {
        completed = true
        requestId?.let { SpeechInput.finish(it, text, error) }
        finish()
    }

    override fun onDestroy() {
        if (isFinishing && !completed) {
            requestId?.let { SpeechInput.finish(it, error = "Nhận giọng nói đã bị gián đoạn.") }
        }
        super.onDestroy()
    }
}
