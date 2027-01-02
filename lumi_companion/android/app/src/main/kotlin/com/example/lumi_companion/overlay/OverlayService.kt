package com.example.lumi_companion.overlay

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.BitmapFactory
import android.graphics.PixelFormat
import android.graphics.Color
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.DisplayMetrics
import android.util.Log
import android.view.Gravity
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowInsets
import android.view.WindowManager
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import androidx.core.app.NotificationCompat
import com.example.lumi_companion.MainActivity
import com.example.lumi_companion.R
import com.example.lumi_companion.SpeechInput
import com.example.lumi_companion.VoiceStartActivity
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

class OverlayService : Service() {
    companion object {
        private const val CHANNEL_ID = "lumi_overlay"
        private const val NOTIFICATION_ID = 1001
        private const val ACTION_STOP = "com.example.lumi_companion.STOP_OVERLAY"
        private const val PREFERENCES = "lumi_overlay_position"
        private const val TAG = "LumiOverlay"

        var isRunning = false
            private set
        var onStateChanged: ((Boolean) -> Unit)? = null
        var onStartResult: ((String?) -> Unit)? = null
        var onVoicePromptVisibilityChanged: ((Boolean) -> Unit)? = null
        var onPrepareVoice: (((Boolean) -> Unit) -> Unit)? = null
        var onVoiceEvent: ((String, String?) -> Unit)? = null
        var onAnimation: ((String, String) -> Unit)? = null
    }

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null
    private var layout: WindowManager.LayoutParams? = null
    private var chatEngine: FlutterEngine? = null
    private var chatView: FlutterView? = null
    private var chatRoot: FrameLayout? = null
    private var chatLayout: WindowManager.LayoutParams? = null
    private var chatChannel: MethodChannel? = null
    private var ikiView: IkiCharacterView? = null
    private var animationPanel: View? = null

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
        try {
            if (!Settings.canDrawOverlays(this)) {
                throw SecurityException("Chưa được cấp quyền hiển thị trên ứng dụng khác.")
            }
            startForeground(NOTIFICATION_ID, buildNotification())
            if (overlayView == null) showOverlay()
            isRunning = true
            onStateChanged?.invoke(true)
            onStartResult?.invoke(null)
        } catch (error: Exception) {
            Log.e(TAG, "Không thể hiển thị Lumi", error)
            onStartResult?.invoke(error.message ?: "Không thể hiển thị Lumi.")
            stopSelf()
        } finally {
            onStartResult = null
        }
        return START_NOT_STICKY
    }

    private fun buildNotification(): android.app.Notification {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Lumi trên màn hình",
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val open = PendingIntent.getActivity(
            this, 0, openIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stop = PendingIntent.getService(
            this, 1, Intent(this, OverlayService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_notification)
            .setContentTitle("Lumi đang hiển thị")
            .setContentText("Chạm để mở ứng dụng hoặc chọn Ẩn Lumi.")
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(0, "Ẩn Lumi", stop)
            .build()
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun screenBounds(): Rect {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val metrics = windowManager.currentWindowMetrics
            val bounds = metrics.bounds
            val insets = metrics.windowInsets.getInsetsIgnoringVisibility(
                WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
            )
            return Rect(
                insets.left,
                insets.top,
                bounds.width() - insets.right,
                bounds.height() - insets.bottom,
            )
        }
        @Suppress("DEPRECATION")
        val metrics = DisplayMetrics().also { windowManager.defaultDisplay.getRealMetrics(it) }
        val statusBarId = resources.getIdentifier("status_bar_height", "dimen", "android")
        val statusBarHeight = if (statusBarId == 0) 0 else resources.getDimensionPixelSize(statusBarId)
        return Rect(0, statusBarHeight, metrics.widthPixels, metrics.heightPixels)
    }

    private fun clampPosition(params: WindowManager.LayoutParams) {
        val bounds = screenBounds()
        params.x = params.x.coerceIn(bounds.left, (bounds.right - params.width).coerceAtLeast(bounds.left))
        params.y = params.y.coerceIn(bounds.top, (bounds.bottom - params.height).coerceAtLeast(bounds.top))
    }

    private fun showOverlay() {
        val bitmap = assets.open("flutter_assets/assets/images/lumi_master.png").use {
            BitmapFactory.decodeStream(it)
        } ?: throw IllegalStateException("Không thể đọc ảnh nhân vật Lumi.")

        val root = FrameLayout(this)
        val menu = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            visibility = View.GONE
            background = GradientDrawable().apply {
                cornerRadius = dp(12).toFloat()
                setColor(0xEE4A286D.toInt())
            }
        }
        val image = ImageView(this).apply {
            setImageBitmap(bitmap)
            scaleType = ImageView.ScaleType.FIT_CENTER
            contentDescription = "Lumi. Kéo để di chuyển."
            setOnClickListener {
                menu.visibility = if (menu.visibility == View.VISIBLE) View.GONE else View.VISIBLE
            }
        }
        root.addView(
            image,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            ),
        )
        val animation = IkiCharacterView(
            this,
            onReady = {
                ikiView?.visibility = View.VISIBLE
                image.visibility = View.INVISIBLE
            },
            onFailure = {
                ikiView?.let {
                    root.removeView(it)
                    it.release()
                }
                ikiView = null
                onAnimation = null
                image.visibility = View.VISIBLE
                Toast.makeText(this, "Không thể hiển thị hoạt ảnh Lumi; đang dùng ảnh tĩnh.", Toast.LENGTH_LONG).show()
            },
        ).apply { visibility = View.INVISIBLE }
        ikiView = animation
        onAnimation = { kind, value -> animation.command(kind, value) }
        root.addView(
            animation,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            ),
        )
        fun menuOption(label: String, action: () -> Unit): TextView =
            TextView(this).apply {
                text = label
                textSize = 16f
                gravity = Gravity.CENTER
                setTextColor(Color.WHITE)
                setOnClickListener {
                    menu.visibility = View.GONE
                    action()
                }
            }
        menu.addView(menuOption("Chat", ::showChat), LinearLayout.LayoutParams(-1, dp(44)))
        menu.addView(menuOption("Hoạt ảnh", ::showAnimationPanel), LinearLayout.LayoutParams(-1, dp(44)))
        menu.addView(menuOption("Đối thoại", {
            try {
                startActivity(Intent(this, VoiceStartActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (error: SecurityException) {
                Log.e(TAG, "Không thể mở đối thoại", error)
                android.widget.Toast.makeText(this, "Không thể bắt đầu đối thoại.", android.widget.Toast.LENGTH_LONG).show()
            }
        }), LinearLayout.LayoutParams(-1, dp(44)))
        root.addView(menu, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM))
        val close = TextView(this).apply {
            text = "×"
            textSize = 24f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            contentDescription = "Ẩn Lumi"
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0xBB4A286D.toInt())
            }
            setOnClickListener { stopSelf() }
        }
        root.addView(close, FrameLayout.LayoutParams(dp(36), dp(36), Gravity.TOP or Gravity.END))

        onPrepareVoice = { callback ->
            val existingChannel = chatChannel
            if (existingChannel == null) {
                callback(true)
            } else {
                existingChannel.invokeMethod("prepareVoice", null, object : MethodChannel.Result {
                    override fun success(result: Any?) { callback(chatChannel === existingChannel && result == true) }
                    override fun error(code: String, message: String?, details: Any?) { callback(false) }
                    override fun notImplemented() { callback(false) }
                })
            }
        }
        onVoiceEvent = { type, text ->
            chatChannel?.invokeMethod("voiceEvent", mapOf("type" to type, "text" to text))
        }

        val saved = getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val bounds = screenBounds()
        val params = WindowManager.LayoutParams(
            dp(150),
            dp(220),
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = saved.getInt("x", bounds.right - width)
            y = saved.getInt("y", dp(160))
        }
        clampPosition(params)
        val slop = ViewConfiguration.get(this).scaledTouchSlop
        var startX = 0
        var startY = 0
        var downX = 0f
        var downY = 0f
        var dragging = false
        val touchListener = View.OnTouchListener { view, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startX = params.x
                    startY = params.y
                    downX = event.rawX
                    downY = event.rawY
                    dragging = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - downX
                    val dy = event.rawY - downY
                    if (abs(dx) > slop || abs(dy) > slop) dragging = true
                    if (dragging) {
                        params.x = startX + dx.toInt()
                        params.y = startY + dy.toInt()
                        clampPosition(params)
                        windowManager.updateViewLayout(root, params)
                    }

                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (dragging) {
                        saved.edit().putInt("x", params.x).putInt("y", params.y).apply()
                    } else {
                        view.performClick()
                    }
                    true
                }
                MotionEvent.ACTION_CANCEL -> true
                else -> false
            }
        }
        animation.setOnClickListener {
            menu.visibility = if (menu.visibility == View.VISIBLE) View.GONE else View.VISIBLE
        }
        animation.setOnTouchListener(touchListener)
        image.setOnTouchListener(touchListener)
        windowManager.addView(root, params)
        overlayView = root
        onVoicePromptVisibilityChanged = { visible ->
            root.visibility = if (visible) View.VISIBLE else View.INVISIBLE
        }
        layout = params
    }

    private fun showAnimationPanel() {
        if (animationPanel != null) return
        if (ikiView == null) {
            Toast.makeText(this, "Hoạt ảnh Lumi chưa sẵn sàng.", Toast.LENGTH_SHORT).show()
            return
        }
        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), dp(10), dp(12), dp(10))
            background = GradientDrawable().apply {
                cornerRadius = dp(18).toFloat()
                setColor(0xF527193B.toInt())
            }
        }
        fun button(label: String, action: () -> Unit): TextView = TextView(this).apply {
            text = label
            textSize = 15f
            setTextColor(Color.WHITE)
            setPadding(dp(12), dp(10), dp(12), dp(10))
            setOnClickListener { action() }
        }
        container.addView(button("Đóng  ×") { hideAnimationPanel() })
        fun section(title: String, kind: String, items: List<Pair<String, String>>) {
            container.addView(TextView(this).apply {
                text = title
                textSize = 17f
                setTextColor(0xFFDAB6FF.toInt())
                setPadding(dp(8), dp(12), 0, dp(4))
            })
            items.forEach { (label, value) ->
                container.addView(button(label) { onAnimation?.invoke(kind, value) })
            }
        }
        section("Biểu cảm", "expression", listOf(
            "Mỉm cười" to "smile", "Cười" to "laugh", "Nháy mắt" to "wink",
            "Giận" to "angry", "Buồn" to "sad", "Ngạc nhiên" to "surprised",
            "Ngại ngùng" to "shy", "Lo lắng" to "nervous", "Nhẹ nhõm" to "relieved",
            "Tinh nghịch" to "smug", "Không ấn tượng" to "unimpressed", "Dừng biểu cảm" to "stop",
        ))
        section("Hành động", "motion", listOf(
            "Gật đầu" to "Nod", "Lắc đầu" to "Shake", "Nghiêng đầu" to "Tilt",
            "Giật mình" to "Flinch", "Nhún nhảy" to "Bounce", "Ủ rũ" to "Droop",
            "Nháy mắt" to "Wink", "Cười khúc khích" to "Giggle", "Cúi chào" to "Bow",
            "Quay mặt đi" to "TurnAway", "Vẫy tay phải" to "WaveR", "Vẫy tay trái" to "WaveL",
        ))
        section("Trạng thái", "loop", listOf(
            "Bình thường" to "Idle", "Lắng nghe" to "Listening",
            "Suy nghĩ" to "Thinking", "Đung đưa" to "Swaying",
        ))
        val scroll = ScrollView(this).apply { addView(container) }
        val bounds = screenBounds()
        val params = WindowManager.LayoutParams(
            minOf(dp(250), bounds.width()), minOf(dp(480), bounds.height()),
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = bounds.left
            y = bounds.top + dp(8)
            clampPosition(this)
        }
        try {
            windowManager.addView(scroll, params)
            animationPanel = scroll
        } catch (error: RuntimeException) {
            Log.e(TAG, "Không thể mở bảng hoạt ảnh", error)
            Toast.makeText(this, "Không thể mở bảng hoạt ảnh.", Toast.LENGTH_LONG).show()
        }
    }

    private fun hideAnimationPanel() {
        animationPanel?.let { windowManager.removeView(it) }
        animationPanel = null
    }

    private fun chatWindowLayout(): WindowManager.LayoutParams {
        val bounds = screenBounds()
        val width = minOf(dp(380), bounds.width())
        val height = minOf(dp(560), bounds.height())
        return WindowManager.LayoutParams(
            width,
            height,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = bounds.left + (bounds.width() - width) / 2
            y = bounds.top + dp(8)
            softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
            title = "Lumi Chat"
            clampPosition(this)
        }
    }

    private fun showChat() {
        if (chatRoot != null) return
        try {
            val engine = chatEngine ?: FlutterEngine(applicationContext).also { newEngine ->
                chatEngine = newEngine
                MethodChannel(
                    newEngine.dartExecutor.binaryMessenger,
                    "com.example.lumi_companion/speech_input",
                ).setMethodCallHandler { call, result ->
                    if (call.method == "recognize") {
                        SpeechInput.start(this, newEngine, result) {
                            chatRoot?.visibility = View.VISIBLE
                            overlayView?.visibility = View.VISIBLE
                        }
                        if (SpeechInput.isActive(newEngine)) {
                            chatRoot?.visibility = View.INVISIBLE
                            overlayView?.visibility = View.INVISIBLE
                        }
                    } else {
                        result.notImplemented()
                    }
                }
                val channel = MethodChannel(
                    newEngine.dartExecutor.binaryMessenger,
                    "com.example.lumi_companion/overlay_chat",
                )
                chatChannel = channel
                channel.setMethodCallHandler { call, result ->
                    when (call.method) {
                        "minimize" -> {
                            hideChat()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                }
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(applicationContext)
                loader.ensureInitializationComplete(applicationContext, null)
                newEngine.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(
                        loader.findAppBundlePath(),
                        "overlayChatMain",
                    ),
                )
            }
            val flutterView = FlutterView(this, FlutterTextureView(this)).apply {
                isFocusable = true
                isFocusableInTouchMode = true
            }
            val root = object : FrameLayout(this) {
                private var keyboardVisibleOnBackDown = false

                private fun isKeyboardVisible(): Boolean {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        return rootWindowInsets?.isVisible(WindowInsets.Type.ime()) == true
                    }
                    val visibleFrame = Rect()
                    getWindowVisibleDisplayFrame(visibleFrame)
                    return screenBounds().bottom - visibleFrame.bottom > dp(100)
                }

                override fun dispatchKeyEvent(event: KeyEvent): Boolean {
                    if (event.keyCode == KeyEvent.KEYCODE_BACK) {
                        if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                            keyboardVisibleOnBackDown = isKeyboardVisible()
                        } else if (event.action == KeyEvent.ACTION_UP && !event.isCanceled) {
                            if (keyboardVisibleOnBackDown || isKeyboardVisible()) {
                                val input = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
                                input.hideSoftInputFromWindow(windowToken, 0)
                            } else {
                                hideChat()
                            }
                            keyboardVisibleOnBackDown = false
                        }
                        return true
                    }
                    return super.dispatchKeyEvent(event)
                }
            }
            root.setOnTouchListener { _, event ->
                if (event.action == MotionEvent.ACTION_OUTSIDE) {
                    hideChat()
                    true
                } else {
                    false
                }
            }
            root.addView(
                flutterView,
                FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    FrameLayout.LayoutParams.MATCH_PARENT,
                ),
            )
            root.viewTreeObserver.addOnGlobalLayoutListener {
                val visibleFrame = Rect()
                val location = IntArray(2)
                root.getWindowVisibleDisplayFrame(visibleFrame)
                root.getLocationOnScreen(location)
                val visibleHeight = (visibleFrame.bottom - location[1])
                    .coerceIn(0, root.height)
                val childLayout = flutterView.layoutParams
                val height = if (visibleHeight == root.height) {
                    FrameLayout.LayoutParams.MATCH_PARENT
                } else {
                    visibleHeight
                }
                if (childLayout.height != height) {
                    childLayout.height = height
                    flutterView.layoutParams = childLayout
                }
            }
            val params = chatWindowLayout()
            flutterView.attachToFlutterEngine(engine)
            try {
                windowManager.addView(root, params)
            } catch (error: Exception) {
                flutterView.detachFromFlutterEngine()
                throw error
            }
            chatView = flutterView
            chatRoot = root
            chatLayout = params
            engine.lifecycleChannel.appIsResumed()
            chatChannel?.invokeMethod("opened", null)
        } catch (error: Exception) {
            Log.e(TAG, "Không thể mở chat nổi", error)
            android.widget.Toast.makeText(
                this,
                "Không thể mở chat Lumi. Vui lòng thử lại.",
                android.widget.Toast.LENGTH_LONG,
            ).show()
        }
    }

    private fun hideChat() {
        val root = chatRoot ?: return
        val input = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
        input.hideSoftInputFromWindow(root.windowToken, 0)
        chatChannel?.invokeMethod("hidden", null)
        chatEngine?.lifecycleChannel?.appIsInactive()
        chatEngine?.lifecycleChannel?.appIsPaused()
        chatView?.detachFromFlutterEngine()
        windowManager.removeView(root)
        chatView = null
        chatRoot = null
        chatLayout = null
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        val view = overlayView ?: return
        val params = layout ?: return
        clampPosition(params)
        windowManager.updateViewLayout(view, params)
        val currentChat = chatRoot
        if (currentChat != null) {
            val newLayout = chatWindowLayout()
            windowManager.updateViewLayout(currentChat, newLayout)
            chatLayout = newLayout
        }
    }

    override fun onDestroy() {
        stopService(Intent(this, VoiceConversationService::class.java))
        hideAnimationPanel()
        chatEngine?.let { SpeechInput.cancel(it) }
        hideChat()
        chatChannel?.setMethodCallHandler(null)
        chatEngine?.destroy()
        chatChannel = null
        chatEngine = null
        overlayView?.let { windowManager.removeView(it) }
        overlayView = null
        ikiView?.release()
        ikiView = null
        onAnimation = null
        onVoicePromptVisibilityChanged = null
        onPrepareVoice = null
        onVoiceEvent = null
        layout = null
        isRunning = false
        onStateChanged?.invoke(false)
        super.onDestroy()
    }
}
