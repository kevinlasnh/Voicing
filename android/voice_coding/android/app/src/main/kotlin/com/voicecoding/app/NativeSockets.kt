package com.voicecoding.app

import android.net.ConnectivityManager
import android.net.LinkAddress
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import okhttp3.Dns
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import java.net.Inet4Address
import java.net.InetAddress
import java.net.URI
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * 原生套接字的所有权集中在一个引擎实例。路由查询放到后台，主线程只登记
 * 请求和分发结果。每次回调校验所属连接，旧 socket 的迟到事件不能影响新连接。
 */
internal class NativeSockets(private val connectivity: ConnectivityManager) :
    EventChannel.StreamHandler {
    private val logTag = "VoicingNativeWs"
    private val main = Handler(Looper.getMainLooper())
    private val routes = Executors.newFixedThreadPool(2)
    private val baseClient = OkHttpClient()
    private val links = mutableMapOf<Int, Link>()
    private val earlyEvents = mutableListOf<Map<String, Any?>>()
    private var sink: EventChannel.EventSink? = null
    private var disposed = false
    private var nextId = 1

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        earlyEvents.forEach { events.success(it) }
        earlyEvents.clear()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
        // 热重启或引擎解绑时 Dart 已丢弃连接表，原生侧也必须同步回收。
        abortAll()
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (disposed) {
            result.error("disposed", "Engine is detached", null)
            return
        }
        val id = call.argument<Int>("id")
        when (call.method) {
            "connectWifiWebSocket" -> {
                val url = call.argument<String>("url")
                val timeout = call.argument<Int>("timeoutMs") ?: 8000
                if (url.isNullOrBlank() || timeout <= 0) {
                    result.error("invalid_url", "Invalid WebSocket arguments", null)
                    return
                }
                while (links.containsKey(nextId)) nextId++
                val key = id ?: nextId++
                if (links.containsKey(key)) {
                    result.error("duplicate_id", "WebSocket id in use", null)
                    return
                }
                val link = Link(key)
                links[key] = link
                routes.execute {
                    try {
                        val builder = baseClient.newBuilder()
                            .connectTimeout(timeout.toLong(), TimeUnit.MILLISECONDS)
                            .readTimeout(0, TimeUnit.MILLISECONDS)
                        val network = selectNetwork(URI(url).host)
                        if (network != null) {
                            builder.socketFactory(network.socketFactory).dns(object : Dns {
                                override fun lookup(hostname: String): List<InetAddress> =
                                    network.getAllByName(hostname).toList()
                            })
                        }
                        val client = builder.build()
                        val request = Request.Builder().url(url).build()
                        main.post {
                            if (links[key] !== link) return@post
                            try {
                                link.socket = client.newWebSocket(request, link)
                            } catch (error: Exception) {
                                link.fail(error)
                            }
                        }
                    } catch (error: Exception) {
                        main.post { link.fail(error) }
                    }
                }
                result.success(key)
            }
            "sendWebSocketMessage" -> {
                val message = call.argument<String>("message") ?: ""
                val socket = id?.let { links[it]?.socket }
                when {
                    socket == null -> result.error("not_connected", "WebSocket not connected", null)
                    !socket.send(message) -> result.error("send_failed", "Message refused", null)
                    else -> result.success(true)
                }
            }
            "closeWebSocket" -> {
                val code = call.argument<Int>("code") ?: 1000
                val reason = call.argument<String>("reason") ?: ""
                id?.let { links.remove(it) }?.let { link ->
                    // 先摘除所有权，随后 OkHttp 的 onClosed/onFailure 就不会重复上报。
                    val socket = link.socket
                    try {
                        if (socket?.close(code, reason) == false) socket.cancel()
                    } catch (_: IllegalArgumentException) {
                        socket?.cancel()
                    }
                    emit(link.id, "closed", mapOf("code" to code, "reason" to reason))
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun selectNetwork(host: String?): Network? {
        // 局域网优先同网段物理 WiFi。组网地址走 VPN 默认路由。
        // API 21/22 不支持 activeNetwork，未指定网络时由系统默认套接字选路。
        if (!isTailscaleCgnatHost(host)) {
            findCurrentWifiNetwork(connectivity, host)?.let { return it }
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return null
        return connectivity.activeNetwork ?: throw IllegalStateException("No usable network")
    }

    private inner class Link(val id: Int) : WebSocketListener() {
        var socket: WebSocket? = null

        override fun onOpen(webSocket: WebSocket, response: Response) {
            main.post { if (links[id] === this) emit(id, "open") }
        }

        override fun onMessage(webSocket: WebSocket, text: String) {
            main.post {
                if (links[id] === this) emit(id, "message", mapOf("data" to text))
            }
        }

        override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
            // 1005 是对端未给出关闭码的占位，不能作为合法关闭码发回。
            webSocket.close(1000, null)
        }

        override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
            main.post {
                if (links[id] !== this) return@post
                links.remove(id)
                emit(id, "closed", mapOf("code" to code, "reason" to reason))
            }
        }

        override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
            main.post { fail(t) }
        }

        fun fail(error: Throwable) {
            if (links[id] !== this) return
            links.remove(id)
            Log.w(logTag, "WebSocket failure id=$id type=${error.javaClass.simpleName}")
            emit(id, "failure", mapOf("message" to (error.message ?: "WebSocket failure")))
        }
    }

    private fun emit(id: Int, event: String, extra: Map<String, Any?> = emptyMap()) {
        if (disposed) return
        val payload = mapOf("id" to id, "event" to event) + extra
        val target = sink
        if (target == null) earlyEvents.add(payload) else target.success(payload)
    }

    private fun abortAll() {
        links.values.forEach { it.socket?.cancel() }
        links.clear()
        earlyEvents.clear()
    }

    fun dispose() {
        if (disposed) return
        disposed = true
        sink = null
        abortAll()
        routes.shutdownNow()
        baseClient.dispatcher.cancelAll()
        baseClient.dispatcher.executorService.shutdown()
        baseClient.connectionPool.evictAll()
        main.removeCallbacksAndMessages(null)
    }

    private fun findCurrentWifiNetwork(
        connectivityManager: ConnectivityManager,
        targetHost: String?
    ): Network? {
        val networks = connectivityManager.allNetworks
        val targetAddress = parseIpv4Address(targetHost)

        // 分级挑选，取代原来的「必须 WiFi 且非 VPN」硬判定。
        // routed* 记录命中目标网段的网络，best* 记录优先级最高（tier 最小）的网络。
        var routedNetwork: Network? = null
        var routedTier = Int.MAX_VALUE
        var routedInterfaceName: String? = null
        var bestNetwork: Network? = null
        var bestTier = Int.MAX_VALUE
        var bestInterfaceName: String? = null

        for (network in networks) {
            val capabilities = connectivityManager.getNetworkCapabilities(network) ?: continue
            val tier = wifiCapabilityTier(capabilities) ?: continue
            val linkProperties = connectivityManager.getLinkProperties(network)
            val interfaceName = linkProperties?.interfaceName
            val routeMatchesTarget =
                targetAddress != null &&
                    linkProperties?.linkAddresses?.any {
                        linkAddressContains(it, targetAddress)
                    } == true
            Log.i(
                logTag,
                "WiFi candidate network=$network tier=$tier iface=$interfaceName " +
                    "routeMatchesTarget=$routeMatchesTarget " +
                    describeCapabilities(capabilities)
            )
            if (routeMatchesTarget && tier < routedTier) {
                routedNetwork = network
                routedTier = tier
                routedInterfaceName = interfaceName
            }
            if (tier < bestTier) {
                bestNetwork = network
                bestTier = tier
                bestInterfaceName = interfaceName
            }
        }

        if (routedNetwork != null) {
            Log.i(
                logTag,
                "Selected routed WiFi network=$routedNetwork tier=$routedTier iface=$routedInterfaceName"
            )
            return routedNetwork
        }

        if (bestNetwork != null) {
            Log.i(
                logTag,
                "Selected best-effort WiFi network=$bestNetwork tier=$bestTier iface=$bestInterfaceName"
            )
            return bestNetwork
        }

        Log.w(
            logTag,
            "No WiFi-capable network found among ${networks.size} networks"
        )
        return null
    }

    /**
     * 2026-09-25 新增：给候选网络分级，取代原先「TRANSPORT_WIFI 且 NET_CAPABILITY_NOT_VPN」
     * 的硬判定。
     *
     * 背景：用户手机开启 Tailscale 后完全连不上 PC。原实现把「非 VPN」当成物理 WiFi 的必要
     * 条件，一旦 capability 组合变化就一个候选都匹配不到，而且调用方会直接报
     * "Physical WiFi network is unavailable" 且不做任何回退。Android 9 起 VPN 调用
     * setUnderlyingNetworks() 后，系统会把底层网络的 transport 传播给 VPN 网络，
     * capability 组合因此不再稳定。
     *
     * 现在改为：只要这个网络与 WiFi 有关就当作候选，VPN 状态只影响优先级（tier 越小越优先），
     * 不影响「能不能用」。返回 null 表示该网络与 WiFi 完全无关（例如纯蜂窝）。
     */
    private fun wifiCapabilityTier(capabilities: NetworkCapabilities): Int? {
        if (!capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
            return null
        }
        val hasVpnTransport = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
        val notVpn = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
        return when {
            !hasVpnTransport && notVpn -> 0   // 理想：纯物理 WiFi
            !hasVpnTransport -> 1             // 有 WiFi transport 但 capability 异常，仍按物理 WiFi 处理
            else -> 2                         // VPN 网络继承了 WiFi transport，作为最后候选
        }
    }

    /**
     * 2026-09-25 新增：把网络能力展开成可读字符串，用于诊断 VPN / 多网络场景下的选网问题。
     * 只记录 transport 与 capability 名称，不涉及任何用户内容。
     */
    private fun describeCapabilities(capabilities: NetworkCapabilities?): String {
        if (capabilities == null) {
            return "caps=null"
        }
        val transports = mutableListOf<String>()
        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) transports.add("wifi")
        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) transports.add("cell")
        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) transports.add("vpn")
        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) transports.add("eth")
        val caps = mutableListOf<String>()
        if (capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)) caps.add("not_vpn")
        if (capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) caps.add("internet")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)) caps.add("validated")
        return "transports=${transports.joinToString("|")} caps=${caps.joinToString("|")}"
    }

    private fun parseIpv4Address(host: String?): Inet4Address? {
        if (host.isNullOrBlank()) {
            return null
        }
        if (!Regex("""^\d{1,3}(?:\.\d{1,3}){3}$""").matches(host)) {
            return null
        }
        return try {
            val address = InetAddress.getByName(host)
            address as? Inet4Address
        } catch (_: Exception) {
            null
        }
    }

    private fun linkAddressContains(linkAddress: LinkAddress, target: Inet4Address): Boolean {
        val localAddress = linkAddress.address as? Inet4Address ?: return false
        val prefixLength = linkAddress.prefixLength
        if (prefixLength < 0 || prefixLength > 32) {
            return false
        }

        val mask = if (prefixLength == 0) {
            0
        } else {
            -1 shl (32 - prefixLength)
        }
        return (ipv4ToInt(localAddress) and mask) == (ipv4ToInt(target) and mask)
    }

    private fun ipv4ToInt(address: Inet4Address): Int {
        val bytes = address.address
        return ((bytes[0].toInt() and 0xff) shl 24) or
            ((bytes[1].toInt() and 0xff) shl 16) or
            ((bytes[2].toInt() and 0xff) shl 8) or
            (bytes[3].toInt() and 0xff)
    }

    /**
     * 2026-09-25 新增：判断目标地址是否属于 Tailscale 使用的 100.64.0.0/10（CGNAT）段。
     *
     * PC 端现在把 Tailscale 地址作为兜底候选写入 QR payload。手机在 VPN lockdown
     * 模式下无法绕过 VPN 访问局域网，但走隧道可以到达该地址，因此这类目标必须使用
     * 系统默认网络（VPN），而不能绑定物理 WiFi —— 否则连接必然失败。
     */
    private fun isTailscaleCgnatHost(host: String?): Boolean {
        val address = parseIpv4Address(host) ?: return false
        val value = ipv4ToInt(address)
        // 100.64.0.0/10（RFC 6598 共享地址段）：
        // 掩码 0xFFC00000 的有符号 Int 表示为 -4194304，基址 0x64400000 即 100.64.0.0。
        val cgnatMask = -4194304
        val cgnatBase = 0x64400000
        return (value and cgnatMask) == cgnatBase
    }
}
