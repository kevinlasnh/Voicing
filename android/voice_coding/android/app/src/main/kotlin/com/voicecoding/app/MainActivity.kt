package com.voicecoding.app

import android.content.Context
import android.net.ConnectivityManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsAnimationCompat
import androidx.core.view.WindowInsetsCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

/** Activity 只负责 Flutter 通道装配和系统键盘边距。网络快照与套接字拥有
 *  各自的生命周期，引擎解绑时统一撤销监听，避免多次进入应用后重复回调。
 */
class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var keyboardInsetSink: EventChannel.EventSink? = null
    private var lastKeyboardInsetDp = 0.0
    private var hasKeyboardInset = false
    private var sockets: NativeSockets? = null
    private var snapshots: NetworkSnapshots? = null
    private var methods: MethodChannel? = null
    private val streams = mutableListOf<EventChannel>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        installKeyboardInsetListener()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val connectivity = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val links = NativeSockets(connectivity)
        val network = NetworkSnapshots(connectivity)
        sockets = links
        snapshots = network
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        methods = MethodChannel(messenger, "voicing/network").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "getNetworkSnapshot") network.snapshot(result)
                else links.handle(call, result)
            }
        }
        fun stream(name: String, handler: EventChannel.StreamHandler) {
            streams.add(EventChannel(messenger, name).apply { setStreamHandler(handler) })
        }
        stream("voicing/network_events", links)
        stream("voicing/network_state_events", network)
        stream("voicing/keyboard_insets", object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                keyboardInsetSink = events
                events.success(lastKeyboardInsetDp)
            }

            override fun onCancel(arguments: Any?) {
                keyboardInsetSink = null
            }
        })
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        methods?.setMethodCallHandler(null)
        methods = null
        streams.forEach { it.setStreamHandler(null) }
        streams.clear()
        keyboardInsetSink = null
        snapshots?.dispose()
        snapshots = null
        sockets?.dispose()
        sockets = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        ViewCompat.setOnApplyWindowInsetsListener(window.decorView, null)
        ViewCompat.setWindowInsetsAnimationCallback(window.decorView, null)
        mainHandler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    private fun installKeyboardInsetListener() {
        val rootView = window.decorView
        ViewCompat.setOnApplyWindowInsetsListener(rootView) { _, insets ->
            emitKeyboardInset(insets)
            insets
        }
        ViewCompat.setWindowInsetsAnimationCallback(
            rootView,
            object : WindowInsetsAnimationCompat.Callback(DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
                override fun onProgress(
                    insets: WindowInsetsCompat,
                    runningAnimations: MutableList<WindowInsetsAnimationCompat>
                ): WindowInsetsCompat {
                    emitKeyboardInset(insets)
                    return insets
                }
            }
        )
        ViewCompat.requestApplyInsets(rootView)
    }

    private fun emitKeyboardInset(insets: WindowInsetsCompat) {
        val imeBottomPx = insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
        val imeBottomDp = imeBottomPx / resources.displayMetrics.density.toDouble()
        if (hasKeyboardInset && abs(imeBottomDp - lastKeyboardInsetDp) < 0.1) {
            return
        }
        lastKeyboardInsetDp = imeBottomDp
        hasKeyboardInset = true

        if (Looper.myLooper() == Looper.getMainLooper()) {
            keyboardInsetSink?.success(imeBottomDp)
        } else {
            mainHandler.post {
                keyboardInsetSink?.success(imeBottomDp)
            }
        }
    }
}
