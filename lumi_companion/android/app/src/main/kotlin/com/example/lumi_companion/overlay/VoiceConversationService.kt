package com.example.lumi_companion.overlay

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.ActivityNotFoundException
import android.content.pm.ServiceInfo
import android.database.sqlite.SQLiteException
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.AlarmClock
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import android.view.Gravity
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.core.app.NotificationCompat
import com.example.lumi_companion.MainActivity
import com.example.lumi_companion.R
import com.example.lumi_companion.reminder.ReminderPermissionException
import com.example.lumi_companion.reminder.ReminderScheduler
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.UUID
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.format.DateTimeParseException

class VoiceConversationService : Service() {
    companion object {
        private const val TAG = "LumiVoice"
        private const val CHANNEL_ID = "lumi_voice_conversation"
        private const val NOTIFICATION_ID = 1002
        private const val ACTION_STOP = "com.example.lumi_companion.STOP_VOICE"
        const val ACTION_START_WAKE = "com.example.lumi_companion.START_WAKE"
        const val ACTION_START_MANUAL = "com.example.lumi_companion.START_MANUAL_VOICE"
        var isRunning = false
            private set
        var isWakeActive = false
            private set
        var onStartResult: ((String?) -> Unit)? = null
        var onWakeStateChanged: ((Boolean) -> Unit)? = null
    }

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var windowManager: WindowManager
    private var statusView: LinearLayout? = null
    private var statusText: TextView? = null
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var recognizer: SpeechRecognizer? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var ttsFailed = false
    private data class Speech(val id: String, val text: String, val result: MethodChannel.Result)
    private var speech: Speech? = null
    private var pendingExpression: String? = null
    private var pendingMotion: String? = null
    private var stopped = false
    private var wakeMode = false
    private var inConversation = false
    private var waitingForVoicePreparation = false
    private var waitingForDetectorRelease = false
    private var greetingPending = false
    private var wakeDetector: WakeWordDetector? = null
    private var conversationGeneration = 0
    private val resumeWake = Runnable {
        if (!stopped && wakeMode && !inConversation && !waitingForVoicePreparation) {
            startWakeDetector()
        }
    }
    private val voicePreparationTimeout = Runnable {
        if (waitingForDetectorRelease) {
            val message = "Không thể chuyển micro sang đối thoại. Chế độ nghe đã dừng."
            completeStart(message)
            Toast.makeText(this, message, Toast.LENGTH_LONG).show()
            stopSelf()
        } else if (waitingForVoicePreparation) {
            endWithMessage("Không thể chuẩn bị đối thoại. Vui lòng thử lại.")
        }
    }
    private val startupTimeout = Runnable { endWithMessage("Không thể khởi động đối thoại. Vui lòng thử lại.") }
    private val listenTimeout = Runnable { endWithMessage("Lumi đã dừng nghe vì không có lời nói.") }
    private val speakTimeout = Runnable {
        tts?.stop()
        finishSpeech(error = "Giọng đọc không phản hồi. Phiên đối thoại đã dừng.")
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_START_MANUAL) {
            if (isRunning) {
                startManualConversation()
            } else {
                completeStart("Chế độ nghe câu gọi đã dừng. Vui lòng thử lại.")
                stopSelf()
            }
            return START_NOT_STICKY
        }
        if (isRunning) {
            onStartResult?.invoke("Lumi đang sử dụng micro. Hãy dừng phiên hiện tại trước.")
            onStartResult = null
            return START_NOT_STICKY
        }
        try {
            wakeMode = intent?.action == ACTION_START_WAKE
            val notification = buildNotification(
                if (wakeMode) "Đang chuẩn bị nghe câu gọi" else "Đang chuẩn bị đối thoại",
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            isRunning = true
            if (wakeMode) {
                startWakeDetector()
            } else {
                showStatus()
                initializeTts()
                startEngine()
                completeStart(null)
            }
        } catch (error: Exception) {
            Log.e(TAG, "Không thể bắt đầu đối thoại", error)
            val message = "Không thể bắt đầu đối thoại. Kiểm tra quyền micro và thử lại."
            if (onStartResult != null) completeStart(message)
            else Toast.makeText(this, message, Toast.LENGTH_LONG).show()
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun completeStart(error: String?) {
        val callback = onStartResult
        onStartResult = null
        callback?.invoke(error)
    }

    private fun startWakeDetector() {
        if (stopped || !wakeMode) return
        updateStatus("Đang chuẩn bị nghe câu gọi")
        val detector = WakeWordDetector(
            context = this,
            onReady = {
                if (!stopped) {
                    if (!isWakeActive) {
                        isWakeActive = true
                        onWakeStateChanged?.invoke(true)
                        completeStart(null)
                    }
                    updateStatus("Đang chờ gọi Lumi")
                }
            },
            onDetected = { onWakeDetected() },
            onError = { message ->
                if (onStartResult != null) completeStart(message)
                else Toast.makeText(this, message, Toast.LENGTH_LONG).show()
                stopSelf()
            },
        )
        wakeDetector = detector
        detector.start()
    }

    private fun onWakeDetected() {
        if (stopped || !wakeMode || waitingForVoicePreparation) return
        wakeDetector = null
        prepareConversation(greet = true)
    }

    private fun startManualConversation() {
        if (!isRunning || !wakeMode || !isWakeActive) {
            completeStart("Chế độ nghe câu gọi chưa sẵn sàng.")
            return
        }
        if (inConversation || waitingForVoicePreparation) {
            completeStart("Lumi đang trong phiên đối thoại.")
            return
        }
        handler.removeCallbacks(resumeWake)
        val detector = wakeDetector
        if (detector == null) {
            prepareConversation(greet = false)
            return
        }
        waitingForVoicePreparation = true
        waitingForDetectorRelease = true
        updateStatus("Đang chuyển sang đối thoại")
        handler.postDelayed(voicePreparationTimeout, 20000)
        detector.stop {
            if (stopped || !waitingForDetectorRelease) return@stop
            wakeDetector = null
            waitingForDetectorRelease = false
            handler.removeCallbacks(voicePreparationTimeout)
            waitingForVoicePreparation = false
            prepareConversation(greet = false)
        }
    }

    private fun prepareConversation(greet: Boolean) {
        waitingForVoicePreparation = true
        updateStatus("Đang chuẩn bị đối thoại")
        handler.postDelayed(voicePreparationTimeout, 20000)
        val prepareVoice = OverlayService.onPrepareVoice
        if (prepareVoice == null) {
            endWithMessage("Hãy bật Lumi nổi trước khi dùng câu gọi.")
            return
        }
        prepareVoice { ready ->
            if (!waitingForVoicePreparation || stopped) return@prepareVoice
            waitingForVoicePreparation = false
            handler.removeCallbacks(voicePreparationTimeout)
            if (!ready) {
                endWithMessage("Chat Lumi đang bận hoặc chưa sẵn sàng. Vui lòng thử lại.")
            } else {
                try {
                    inConversation = true
                    greetingPending = greet
                    OverlayService.onVoiceEvent?.invoke("started", null)
                    showStatus()
                    initializeTts()
                    startEngine()
                    completeStart(null)
                } catch (error: Exception) {
                    Log.e(TAG, "Không thể mở đối thoại sau câu gọi", error)
                    endWithMessage("Không thể bắt đầu đối thoại. Vui lòng thử lại.")
                }
            }
        }
    }

    private fun buildNotification(status: String): Notification {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Đối thoại với Lumi", NotificationManager.IMPORTANCE_LOW),
            )
        }
        val stop = PendingIntent.getService(
            this, 2, Intent(this, VoiceConversationService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val open = PendingIntent.getActivity(
            this, 2, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_notification)
            .setContentTitle(if (wakeMode) "Nghe câu gọi Lumi" else "Đối thoại với Lumi")
            .setContentText(status)
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(0, if (wakeMode) "Tắt nghe câu gọi" else "Dừng", stop)
            .build()
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun showStatus() {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(12), dp(4), dp(4), dp(4))
            background = GradientDrawable().apply {
                cornerRadius = dp(16).toFloat()
                setColor(0xEE4A286D.toInt())
            }
        }
        val label = TextView(this).apply {
            text = "Đang chuẩn bị..."
            textSize = 14f
            setTextColor(Color.WHITE)
        }
        val stop = TextView(this).apply {
            text = "Dừng"
            textSize = 14f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            contentDescription = "Dừng đối thoại"
            setOnClickListener { finishConversation() }
        }
        root.addView(label, LinearLayout.LayoutParams(0, dp(40), 1f))
        root.addView(stop, LinearLayout.LayoutParams(dp(60), dp(40)))
        val params = WindowManager.LayoutParams(
            dp(270), WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = dp(16)
            title = "Lumi Voice"
        }
        windowManager.addView(root, params)
        statusView = root
        statusText = label
    }

    private fun updateStatus(status: String) {
        statusText?.text = status
        (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
            .notify(NOTIFICATION_ID, buildNotification(status))
    }

    private fun startEngine() {
        val newEngine = FlutterEngine(applicationContext)
        engine = newEngine
        val voiceChannel = MethodChannel(newEngine.dartExecutor.binaryMessenger, "com.example.lumi_companion/voice_conversation")
        channel = voiceChannel
        voiceChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "ready" -> {
                    handler.removeCallbacks(startupTimeout)
                    result.success(null)
                    voiceChannel.invokeMethod("start", null)
                }
                "listen" -> startListening(result)
                "animation" -> {
                    val args = call.arguments as? Map<*, *>
                    val expression = args?.get("expression") as? String
                    val motion = args?.get("motion") as? String
                    val expressions = setOf("none", "smile", "laugh", "wink", "angry", "sad", "surprised", "shy", "nervous", "relieved", "smug", "unimpressed")
                    val motions = setOf("none", "Nod", "Shake", "Tilt", "Flinch", "Bounce", "Droop", "Wink", "Giggle", "Bow", "TurnAway")
                    if (expression !in expressions || motion !in motions) {
                        result.error("ANIMATION_INVALID", "Biểu cảm không hợp lệ.", null)
                    } else {
                        pendingExpression = if (expression == "none") "stop" else expression
                        pendingMotion = if (motion == "none") null else motion
                        result.success(null)
                    }
                }
                "speak" -> {
                    val text = call.arguments as? String
                    if (text.isNullOrBlank()) result.error("VOICE_EMPTY", "Không có nội dung để đọc.", null)
                    else {
                        if (wakeMode) OverlayService.onVoiceEvent?.invoke("assistant", text)
                        startSpeaking(text, result)
                    }
                }
                "openAlarm" -> openAlarm(call.arguments, result)
                "scheduleReminder" -> scheduleReminder(call.arguments, result)
                "warning" -> {
                    Toast.makeText(this, call.arguments as? String ?: "Không thể lưu hội thoại.", Toast.LENGTH_LONG).show()
                    result.success(null)
                }
                "failed" -> {
                    val message = call.arguments as? String ?: "Không thể tiếp tục đối thoại."
                    result.success(null)
                    endWithMessage(message)
                }
                else -> result.notImplemented()
            }
        }
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(applicationContext)
        loader.ensureInitializationComplete(applicationContext, null)
        newEngine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "overlayVoiceMain"),
        )
        handler.postDelayed(startupTimeout, 20000)
    }

    private fun scheduleReminder(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val content = args?.get("content") as? String
        val triggerAt = (args?.get("triggerAt") as? Number)?.toLong()
        val rawDays = args?.get("days")
        if (content == null || triggerAt == null ||
            (rawDays != null && (rawDays !is List<*> || rawDays.any { it !is Int }))) {
            result.error("REMINDER_INVALID", "Nội dung hoặc thời gian lời nhắc không hợp lệ.", null)
            return
        }
        try {
            ReminderScheduler.create(this, content, triggerAt, (rawDays as? List<*>)?.filterIsInstance<Int>() ?: emptyList())
            result.success(null)
        } catch (error: ReminderPermissionException) {
            result.error("REMINDER_PERMISSION", error.message, null)
        } catch (error: IllegalArgumentException) {
            result.error("REMINDER_INVALID", error.message, null)
        } catch (error: SecurityException) {
            Log.e(TAG, "Không thể lên lịch lời nhắc.", error)
            result.error("REMINDER_PERMISSION", "Không thể lên lịch. Kiểm tra quyền nhắc đúng giờ trong Lumi.", null)
        } catch (error: SQLiteException) {
            Log.e(TAG, "Không thể lưu lời nhắc.", error)
            result.error("REMINDER_STORAGE", "Không thể lưu lời nhắc trên điện thoại.", null)
        } catch (error: IllegalStateException) {
            Log.e(TAG, "Không thể lên lịch lời nhắc.", error)
            result.error("REMINDER_FAILED", "Không thể lên lịch lời nhắc. Vui lòng thử lại.", null)
        }
    }

    private fun openAlarm(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val hour = args?.get("hour") as? Int
        val minute = args?.get("minute") as? Int
        val rawDays = args?.get("days") as? List<*>
        val rawDate = args?.get("date")
        if (hour == null || hour !in 0..23 || minute == null || minute !in 0..59 ||
            rawDays == null || rawDays.any { it !is Int || it !in 1..7 }
        ) {
            result.error("ALARM_INVALID", "Giờ hoặc lịch lặp báo thức không hợp lệ.", null)
            return
        }
        val days = rawDays.filterIsInstance<Int>()
        if (days.size != days.toSet().size ||
            (days.isEmpty() && rawDate !is String) ||
            (days.isNotEmpty() && rawDate != null)
        ) {
            result.error("ALARM_INVALID", "Ngày báo thức không hợp lệ.", null)
            return
        }
        if (days.isEmpty()) {
            val date = try {
                LocalDate.parse(rawDate as String)
            } catch (error: DateTimeParseException) {
                result.error("ALARM_INVALID", "Ngày báo thức không hợp lệ.", null)
                return
            }
            val now = LocalDateTime.now()
            val target = date.atTime(hour, minute)
            var next = now.toLocalDate().atTime(hour, minute)
            if (!next.isAfter(now)) next = next.plusDays(1)
            if (!target.isAfter(now.plusMinutes(1)) || target.toLocalDate() != next.toLocalDate()) {
                result.error("ALARM_DATE", "Giờ báo thức đã quá gần hoặc không thể đặt đúng ngày.", null)
                return
            }
        }

        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
            putExtra(AlarmClock.EXTRA_HOUR, hour)
            putExtra(AlarmClock.EXTRA_MINUTES, minute)
            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
            if (days.isNotEmpty()) {
                putIntegerArrayListExtra(
                    AlarmClock.EXTRA_DAYS,
                    ArrayList(days.map { it % 7 + 1 }),
                )
            }
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            if (intent.resolveActivity(packageManager) == null) {
                result.error("ALARM_UNAVAILABLE", "Không tìm thấy ứng dụng Đồng hồ hỗ trợ báo thức.", null)
                return
            }
            startActivity(intent)
            result.success(null)
            handler.post { finishConversation() }
        } catch (error: ActivityNotFoundException) {
            result.error("ALARM_UNAVAILABLE", "Không tìm thấy ứng dụng Đồng hồ hỗ trợ báo thức.", null)
        } catch (error: SecurityException) {
            result.error("ALARM_DENIED", "Android không cho phép mở ứng dụng Đồng hồ.", null)
        }
    }

    private fun startListening(result: MethodChannel.Result) {
        if (greetingPending) {
            greetingPending = false
            startSpeaking("Mình nghe đây.", object : MethodChannel.Result {
                override fun success(value: Any?) { if (!stopped && inConversation) startListening(result) }
                override fun error(code: String, message: String?, details: Any?) {
                    result.error(code, message, details)
                }
                override fun notImplemented() { result.notImplemented() }
            })
            return
        }
        if (recognizer != null || speech != null) {
            result.error("VOICE_BUSY", "Lumi đang xử lý lượt trước.", null)
            return
        }
        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            result.error("VOICE_UNAVAILABLE", "Không tìm thấy dịch vụ nhận dạng giọng nói.", null)
            return
        }
        try {
            val current = SpeechRecognizer.createSpeechRecognizer(this)
            recognizer = current
            current.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onPartialResults(partialResults: Bundle?) {}
                override fun onEvent(eventType: Int, params: Bundle?) {}
                override fun onError(error: Int) {
                    if (recognizer !== current || stopped) return
                    clearRecognizer()
                    val message = when (error) {
                        SpeechRecognizer.ERROR_SPEECH_TIMEOUT, SpeechRecognizer.ERROR_NO_MATCH ->
                            "Lumi đã dừng nghe vì không nhận được lời nói."
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Lumi không có quyền micro."
                        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                            "Nhận dạng giọng nói bị lỗi mạng."
                        else -> "Không thể nhận dạng giọng nói (mã $error)."
                    }
                    endWithMessage(message)
                }
                override fun onResults(results: Bundle?) {
                    if (recognizer !== current || stopped) return
                    val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                    clearRecognizer()
                    if (text.isNullOrBlank()) {
                        endWithMessage("Lumi không nhận được lời nói.")
                    } else {
                        updateStatus("Lumi đang suy nghĩ...")
                        OverlayService.onAnimation?.invoke("loop", "Thinking")
                        if (wakeMode) OverlayService.onVoiceEvent?.invoke("user", text)
                        channel?.invokeMethod("recognized", text)
                    }
                }
            })
            val speechIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "vi-VN")
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            }
            updateStatus("Lumi đang nghe...")
            OverlayService.onAnimation?.invoke("expression", "stop")
            OverlayService.onAnimation?.invoke("loop", "Listening")
            current.startListening(speechIntent)
            handler.postDelayed(listenTimeout, 20000)
            result.success(null)
        } catch (error: SecurityException) {
            clearRecognizer()
            result.error("VOICE_PERMISSION", "Không thể sử dụng micro. Kiểm tra quyền micro.", null)
        } catch (error: IllegalStateException) {
            clearRecognizer()
            result.error("VOICE_LISTEN", "Không thể bắt đầu nghe. Vui lòng thử lại.", null)
        }
    }

    private fun clearRecognizer() {
        handler.removeCallbacks(listenTimeout)
        val current = recognizer
        recognizer = null
        current?.cancel()
        current?.destroy()
    }

    private fun initializeTts() {
        val generation = conversationGeneration
        tts = TextToSpeech(applicationContext) { status ->
            handler.post {
                if (stopped || generation != conversationGeneration) return@post
                val speaker = tts
                if (status != TextToSpeech.SUCCESS || speaker == null ||
                    speaker.setLanguage(Locale.forLanguageTag("vi-VN")) < 0
                ) {
                    ttsFailed = true
                    finishSpeech(error = "Không có giọng đọc tiếng Việt trên điện thoại.")
                    return@post
                }
                speaker.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String) {
                        handler.post {
                            if (speech?.id == utteranceId) {
                                OverlayService.onAnimation?.invoke("loop", "Idle")
                                pendingExpression?.let { OverlayService.onAnimation?.invoke("expression", it) }
                                pendingMotion?.let { OverlayService.onAnimation?.invoke("motion", it) }
                                pendingExpression = null
                                pendingMotion = null
                                OverlayService.onAnimation?.invoke("speaking", "true")
                            }
                        }
                    }
                    override fun onDone(utteranceId: String) {
                        handler.post { if (speech?.id == utteranceId) finishSpeech() }
                    }
                    @Deprecated("Deprecated in Android")
                    override fun onError(utteranceId: String) {
                        handler.post {
                            if (speech?.id == utteranceId) finishSpeech(error = "Không thể phát giọng nói.")
                        }
                    }
                    override fun onError(utteranceId: String, errorCode: Int) = onError(utteranceId)
                })
                ttsReady = true
                speech?.let { playSpeech(it) }
            }
        }
    }

    private fun startSpeaking(text: String, result: MethodChannel.Result) {
        if (speech != null || recognizer != null) {
            result.error("VOICE_BUSY", "Lumi đang xử lý lượt trước.", null)
            return
        }
        if (ttsFailed) {
            result.error("VOICE_TTS", "Không có giọng đọc tiếng Việt trên điện thoại.", null)
            return
        }
        val current = Speech(UUID.randomUUID().toString(), text, result)
        speech = current
        updateStatus("Lumi đang nói...")
        handler.postDelayed(speakTimeout, 90000)
        if (ttsReady) playSpeech(current)
    }

    private fun playSpeech(current: Speech) {
        if (tts?.speak(current.text, TextToSpeech.QUEUE_FLUSH, null, current.id) != TextToSpeech.SUCCESS) {
            finishSpeech(error = "Không thể phát giọng nói.")
        }
    }

    private fun finishSpeech(error: String? = null) {
        handler.removeCallbacks(speakTimeout)
        val current = speech ?: return
        speech = null
        pendingExpression = null
        pendingMotion = null
        OverlayService.onAnimation?.invoke("speaking", "false")
        if (error == null) current.result.success(null)
        else current.result.error("VOICE_TTS", error, null)
    }

    private fun endWithMessage(message: String) {
        if (stopped) return
        if (onStartResult != null) completeStart(message)
        else Toast.makeText(this, message, Toast.LENGTH_LONG).show()
        finishConversation()
    }

    private fun finishConversation() {
        if (stopped) return
        if (wakeMode) {
            waitingForVoicePreparation = false
            waitingForDetectorRelease = false
            handler.removeCallbacks(voicePreparationTimeout)
            stopConversation()
            updateStatus("Đang chuẩn bị nghe câu gọi")
            handler.removeCallbacks(resumeWake)
            handler.postDelayed(resumeWake, 500)
        } else {
            stopSelf()
        }
    }

    private fun stopConversation() {
        pendingExpression = null
        pendingMotion = null
        OverlayService.onAnimation?.invoke("speaking", "false")
        OverlayService.onAnimation?.invoke("expression", "stop")
        OverlayService.onAnimation?.invoke("loop", "Idle")
        conversationGeneration++
        handler.removeCallbacks(listenTimeout)
        handler.removeCallbacks(speakTimeout)
        handler.removeCallbacks(startupTimeout)
        clearRecognizer()
        tts?.stop()
        tts?.shutdown()
        tts = null
        ttsReady = false
        ttsFailed = false
        speech = null
        channel?.invokeMethod("stopped", null)
        channel?.setMethodCallHandler(null)
        engine?.destroy()
        channel = null
        engine = null
        statusView?.let { windowManager.removeView(it) }
        statusView = null
        statusText = null
        if (inConversation) {
            inConversation = false
            OverlayService.onVoiceEvent?.invoke("ended", null)
        }
        greetingPending = false
    }

    override fun onDestroy() {
        stopped = true
        isRunning = false
        handler.removeCallbacks(voicePreparationTimeout)
        handler.removeCallbacks(resumeWake)
        wakeDetector?.stop()
        wakeDetector = null
        stopConversation()
        if (isWakeActive) {
            isWakeActive = false
            onWakeStateChanged?.invoke(false)
        }
        completeStart("Chế độ nghe câu gọi đã dừng.")
        super.onDestroy()
    }
}
