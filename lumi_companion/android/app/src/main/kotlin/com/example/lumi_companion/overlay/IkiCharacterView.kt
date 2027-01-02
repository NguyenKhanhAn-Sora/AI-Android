package com.example.lumi_companion.overlay

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONObject
import java.io.ByteArrayInputStream

@SuppressLint("SetJavaScriptEnabled")
class IkiCharacterView(
    context: Context,
    private val onReady: () -> Unit,
    private val onFailure: () -> Unit,
) : WebView(context) {
    private val main = Handler(Looper.getMainLooper())
    private var ready = false
    private var closed = false
    private val pending = mutableListOf<Pair<String, String>>()
    private val timeout = Runnable { fail("Iki không phản hồi khi khởi tạo") }

    init {
        setBackgroundColor(Color.TRANSPARENT)
        settings.javaScriptEnabled = true
        settings.allowFileAccess = false
        settings.allowContentAccess = false
        settings.domStorageEnabled = false
        addJavascriptInterface(Host(), "LumiHost")
        webChromeClient = WebChromeClient()
        webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = true

            override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
                val url = request.url
                if (url.scheme == "data") return null
                val asset = if (url.scheme == "https" && url.host == "lumi.local") {
                    when (url.path) {
                        "/index.html" -> "iki/index.html" to "text/html"
                        "/player.js" -> "iki/player.js" to "text/javascript"
                        "/model.iki" -> "flutter_assets/assets/Lumi-Animation/lumi.iki" to "application/json"
                        else -> null
                    }
                } else null
                if (asset == null) return denied()
                return try {
                    WebResourceResponse(asset.second, "UTF-8", context.assets.open(asset.first))
                } catch (error: java.io.IOException) {
                    Log.e("LumiIki", "Không thể đọc tài nguyên Iki", error)
                    main.post { fail("Không thể đọc tài nguyên Iki") }
                    denied()
                }
            }

            override fun onRenderProcessGone(view: WebView, detail: android.webkit.RenderProcessGoneDetail): Boolean {
                fail("Bộ hiển thị Iki đã dừng")
                return true
            }
        }
        main.postDelayed(timeout, 15000)
        loadUrl("https://lumi.local/index.html")
    }

    private fun denied() = WebResourceResponse(
        "text/plain", "UTF-8", 403, "Forbidden", emptyMap(),
        ByteArrayInputStream(ByteArray(0)),
    )

    inner class Host {
        @JavascriptInterface
        fun ready() {
            main.post {
                if (closed) return@post
                main.removeCallbacks(timeout)
                ready = true
                onReady()
                val commands = pending.toList()
                pending.clear()
                commands.forEach { command(it.first, it.second) }
            }
        }

        @JavascriptInterface
        fun error(message: String) {
            main.post { fail(message) }
        }
    }

    fun command(kind: String, value: String) {
        if (closed) return
        if (kind !in setOf("expression", "motion", "loop", "speaking")) return
        if (!ready) {
            pending.add(kind to value)
            return
        }
        val argument = if (kind == "speaking") (value == "true").toString() else JSONObject.quote(value)
        evaluateJavascript("window.lumi.$kind($argument)", null)
    }

    private fun fail(message: String) {
        if (closed) return
        Log.e("LumiIki", message)
        main.removeCallbacks(timeout)
        closed = true
        onFailure()
    }

    fun release() {
        main.removeCallbacks(timeout)
        if (ready && !closed) evaluateJavascript("window.lumi.destroy()", null)
        closed = true
        pending.clear()
        removeJavascriptInterface("LumiHost")
        stopLoading()
        destroy()
    }
}
