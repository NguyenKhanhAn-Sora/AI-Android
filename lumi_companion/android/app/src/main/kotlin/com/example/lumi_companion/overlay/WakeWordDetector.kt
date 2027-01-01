package com.example.lumi_companion.overlay

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import com.k2fsa.sherpa.onnx.KeywordSpotter
import com.k2fsa.sherpa.onnx.KeywordSpotterConfig
import com.k2fsa.sherpa.onnx.OnlineModelConfig
import com.k2fsa.sherpa.onnx.OnlineTransducerModelConfig

class WakeWordDetector(
    private val context: Context,
    private val onReady: () -> Unit,
    private val onDetected: () -> Unit,
    private val onError: (String) -> Unit,
) {
    private val handler = Handler(Looper.getMainLooper())
    @Volatile private var stopped = false
    @Volatile private var recorder: AudioRecord? = null
    private val releaseLock = Any()
    private var released = false
    private var releaseCallback: (() -> Unit)? = null

    @SuppressLint("MissingPermission")
    fun start() {
        Thread({
            var spotter: KeywordSpotter? = null
            var input: AudioRecord? = null
            var detected = false
            var failure: String? = null
            try {
                val config = KeywordSpotterConfig(
                    modelConfig = OnlineModelConfig(
                        transducer = OnlineTransducerModelConfig(
                            encoder = "wake_word/encoder.onnx",
                            decoder = "wake_word/decoder.onnx",
                            joiner = "wake_word/joiner.onnx",
                        ),
                        tokens = "wake_word/tokens.txt",
                        numThreads = 1,
                    ),
                    keywordsFile = "wake_word/keywords.txt",
                    keywordsScore = 1.0f,
                    keywordsThreshold = 0.25f,
                    numTrailingBlanks = 1,
                )
                spotter = KeywordSpotter(context.assets, config)
                val stream = spotter.createStream()
                try {
                    if (!stopped) {
                        val minBuffer = AudioRecord.getMinBufferSize(
                            16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT,
                        )
                        check(minBuffer > 0) { "Không hỗ trợ cấu hình micro." }
                        input = AudioRecord(
                            MediaRecorder.AudioSource.MIC, 16000, AudioFormat.CHANNEL_IN_MONO,
                            AudioFormat.ENCODING_PCM_16BIT, maxOf(minBuffer * 2, 6400),
                        )
                        check(input.state == AudioRecord.STATE_INITIALIZED) { "Không thể mở micro." }
                        recorder = input
                        if (!stopped) {
                            input.startRecording()
                            check(input.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                                "Không thể bắt đầu nghe."
                            }
                            val buffer = ShortArray(1600)
                            var ready = false
                            var unavailableSince: Long? = null
                            while (!stopped && !detected) {
                                val count = input.read(buffer, 0, buffer.size)
                                check(count > 0 || stopped) { "Micro ngừng hoạt động (mã $count)." }
                                if (count <= 0) continue
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                    val capture = input.activeRecordingConfiguration
                                    if (capture == null || capture.isClientSilenced) {
                                        val now = SystemClock.elapsedRealtime()
                                        val since = unavailableSince ?: now.also { unavailableSince = it }
                                        check(now - since < 10000) { "Micro đang bị ứng dụng khác chiếm." }
                                        continue
                                    }
                                    unavailableSince = null
                                }
                                if (!ready) {
                                    ready = true
                                    handler.post { if (!stopped) onReady() }
                                }
                                stream.acceptWaveform(FloatArray(count) { buffer[it] / 32768.0f }, 16000)
                                while (!stopped && spotter.isReady(stream)) {
                                    spotter.decode(stream)
                                    if (spotter.getResult(stream).keyword == "LUMI") {
                                        detected = true
                                        break
                                    }
                                }
                            }
                        }
                    }
                } finally {
                    stream.release()
                }
            } catch (error: Exception) {
                Log.e("LumiWake", "Không thể nhận câu gọi", error)
                failure = "Không thể nghe câu gọi. Kiểm tra micro và thử lại."
            } catch (error: LinkageError) {
                Log.e("LumiWake", "Không thể tải bộ nhận câu gọi", error)
                failure = "Điện thoại không hỗ trợ bộ nhận câu gọi này."
            } finally {
                recorder = null
                try {
                    input?.release()
                } finally {
                    try {
                        spotter?.release()
                    } finally {
                        val callback = synchronized(releaseLock) {
                            released = true
                            releaseCallback.also { releaseCallback = null }
                        }
                        if (callback != null) handler.post { callback() }
                    }
                }
            }
            if (!stopped) {
                handler.post {
                    if (!stopped) {
                        if (detected) onDetected()
                        else onError(failure ?: "Chế độ nghe câu gọi đã dừng.")
                    }
                }
            }
        }, "LumiWakeWord").start()
    }

    fun stop(onReleased: (() -> Unit)? = null) {
        val notifyNow = synchronized(releaseLock) {
            stopped = true
            if (released) true else {
                releaseCallback = onReleased
                false
            }
        }
        try {
            recorder?.stop()
        } catch (error: IllegalStateException) {
            Log.w("LumiWake", "Micro đã dừng.", error)
        }
        if (notifyNow && onReleased != null) handler.post { onReleased() }
    }
}
