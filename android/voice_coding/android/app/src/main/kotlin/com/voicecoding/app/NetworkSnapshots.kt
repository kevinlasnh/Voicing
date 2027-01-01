package com.voicecoding.app

import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/** 地址枚举经常伴随一批网络变更回调。独立线程串行采集，执行期间仅记一次
 *  待刷新标记，在最后一次变化后补采，避免在键盘动画所在的主线程遍历接口。
 */
internal class NetworkSnapshots(private val connectivityManager: ConnectivityManager) :
    EventChannel.StreamHandler {
    private val logTag = "VoicingNetwork"
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val scheduled = AtomicBoolean(false)
    private var networkStateSink: EventChannel.EventSink? = null
    private var networkStateCallback: ConnectivityManager.NetworkCallback? = null
    private var collecting = false
    private var dirty = false
    private var disposed = false

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        networkStateSink = events
        startNetworkStateMonitoring()
        emitNetworkSnapshot()
    }

    override fun onCancel(arguments: Any?) {
        networkStateSink = null
        dirty = false
        stopNetworkStateMonitoring()
    }

    fun snapshot(result: MethodChannel.Result) {
        if (disposed) {
            result.error("disposed", "Engine is detached", null)
            return
        }
        worker.execute {
            val snapshot = runCatching { buildNetworkSnapshot() }
            main.post {
                if (disposed) return@post
                snapshot.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error("snapshot_failed", it.message, null) }
                )
            }
        }
    }

    private fun scheduleNetworkSnapshotEmit() {
        if (!scheduled.compareAndSet(false, true)) return
        main.post {
            scheduled.set(false)
            emitNetworkSnapshot()
        }
    }

    private fun emitNetworkSnapshot() {
        if (disposed || networkStateSink == null) return
        if (collecting) {
            dirty = true
            return
        }
        collecting = true
        worker.execute {
            val snapshot = runCatching { buildNetworkSnapshot() }
            main.post {
                collecting = false
                if (disposed) return@post
                snapshot.onSuccess { networkStateSink?.success(it) }
                    .onFailure { Log.w(logTag, "Unable to refresh network snapshot", it) }
                if (dirty) {
                    dirty = false
                    emitNetworkSnapshot()
                }
            }
        }
    }

    fun dispose() {
        if (disposed) return
        disposed = true
        onCancel(null)
        worker.shutdownNow()
        main.removeCallbacksAndMessages(null)
    }

    /**
     * 2026-11-20 新增：构建网络画像快照，供 Dart 侧做跨网络候选排序与自适应重连。
     *
     * 只读取 IPv4 地址 + 前缀长度 + 接口类型，不读 SSID、不申请定位权限，也不
     * 触碰 WebSocket WiFi 绑定/connection id 逻辑。数据来源两层：
     * 1) ConnectivityManager.allNetworks + LinkProperties：带 transport 类型与
     *    真实前缀长度；
     * 2) NetworkInterface.getNetworkInterfaces()：兜底覆盖未注册成 Network 的
     *    接口（部分 VPN / tethering），按 name+ip 去重。
     *
     * 返回结构与 Dart 侧 NetworkSnapshot.fromNativeMap 严格对应：
     * {approximate: false, interfaces: [{name, ip, prefixLength, kind}]}
     */
    private fun buildNetworkSnapshot(): Map<String, Any?> {
        val interfaces = mutableListOf<Map<String, Any?>>()
        val seen = HashSet<String>()
        val kindByInterface = HashMap<String, String>()

        try {
            for (network in connectivityManager.allNetworks) {
                val capabilities = connectivityManager.getNetworkCapabilities(network)
                    ?: continue
                val linkProperties = connectivityManager.getLinkProperties(network)
                    ?: continue
                val interfaceName = linkProperties.interfaceName ?: continue
                val kind = classifyNetworkKind(capabilities)
                kindByInterface[interfaceName] = kind
                for (linkAddress in linkProperties.linkAddresses) {
                    val address = linkAddress.address
                    if (address !is Inet4Address ||
                        address.isLoopbackAddress ||
                        address.isLinkLocalAddress
                    ) {
                        continue
                    }
                    val ip = address.hostAddress ?: continue
                    if (!seen.add("$interfaceName/$ip")) {
                        continue
                    }
                    interfaces.add(
                        mapOf<String, Any?>(
                            "name" to interfaceName,
                            "ip" to ip,
                            "prefixLength" to linkAddress.prefixLength,
                            "kind" to kind
                        )
                    )
                }
            }
        } catch (error: Exception) {
            Log.w(
                logTag,
                "buildNetworkSnapshot: allNetworks enumeration failed: ${error.message}"
            )
        }

        try {
            val networkInterfaces = NetworkInterface.getNetworkInterfaces()
            if (networkInterfaces != null) {
                while (networkInterfaces.hasMoreElements()) {
                    val networkInterface = networkInterfaces.nextElement()
                    val interfaceName = networkInterface.name
                    val kind = kindByInterface[interfaceName]
                        ?: classifyInterfaceName(interfaceName)
                    for (interfaceAddress in networkInterface.interfaceAddresses) {
                        val address = interfaceAddress.address
                        if (address !is Inet4Address ||
                            address.isLoopbackAddress ||
                            address.isLinkLocalAddress
                        ) {
                            continue
                        }
                        val ip = address.hostAddress ?: continue
                        if (!seen.add("$interfaceName/$ip")) {
                            continue
                        }
                        interfaces.add(
                            mapOf<String, Any?>(
                                "name" to interfaceName,
                                "ip" to ip,
                                "prefixLength" to interfaceAddress.networkPrefixLength.toInt(),
                                "kind" to kind
                            )
                        )
                    }
                }
            }
        } catch (error: Exception) {
            Log.w(
                logTag,
                "buildNetworkSnapshot: NetworkInterface enumeration failed: ${error.message}"
            )
        }

        Log.i(logTag, "network snapshot: count=${interfaces.size}")
        return mapOf("approximate" to false, "interfaces" to interfaces)
    }

    /** 依据 NetworkCapabilities 给出接口类型；VPN 优先，避免被底层 WiFi transport 混淆。 */
    private fun classifyNetworkKind(capabilities: NetworkCapabilities?): String {
        if (capabilities == null) {
            return "unknown"
        }
        return when {
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> "vpn"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "mobile"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
            else -> "unknown"
        }
    }

    /** NetworkInterface 兜底枚举没有 transport 信息时，按接口命名约定近似类型。 */
    private fun classifyInterfaceName(interfaceName: String): String {
        val name = interfaceName.lowercase()
        return when {
            name.startsWith("wlan") ||
                name.startsWith("wifi") ||
                name.startsWith("ap") -> "wifi"
            name.startsWith("tun") ||
                name.startsWith("ppp") ||
                name.startsWith("wg") ||
                name.contains("tailscale") -> "vpn"
            name.startsWith("rmnet") ||
                name.startsWith("ccmni") ||
                name.startsWith("wwan") ||
                name.startsWith("radio") -> "mobile"
            name.startsWith("eth") -> "ethernet"
            else -> "unknown"
        }
    }

    /**
     * 2026-11-20 新增：注册全局网络回调，网络可用/丢失/链路属性/能力变化时
     * 重新采集快照并通过 EventChannel 推送。优先注册「所有网络」的回调；若
     * 系统限制空 request，则回退到默认网络回调。任何异常都只降级不崩溃。
     */
    private fun startNetworkStateMonitoring() {
        if (networkStateCallback != null) {
            return
        }
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                scheduleNetworkSnapshotEmit()
            }

            override fun onLost(network: Network) {
                scheduleNetworkSnapshotEmit()
            }

            override fun onLinkPropertiesChanged(
                network: Network,
                linkProperties: LinkProperties
            ) {
                scheduleNetworkSnapshotEmit()
            }

            override fun onCapabilitiesChanged(
                network: Network,
                networkCapabilities: NetworkCapabilities
            ) {
                scheduleNetworkSnapshotEmit()
            }
        }
        try {
            connectivityManager.registerNetworkCallback(
                NetworkRequest.Builder()
                    .removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
                    .build(),
                callback
            )
            networkStateCallback = callback
            Log.i(logTag, "network state monitoring started (all networks)")
        } catch (error: Exception) {
            Log.w(
                logTag,
                "registerNetworkCallback failed, fallback to default: ${error.message}"
            )
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
            try {
                connectivityManager.registerDefaultNetworkCallback(callback)
                networkStateCallback = callback
                Log.i(logTag, "network state monitoring started (default network)")
            } catch (fallbackError: Exception) {
                Log.w(
                    logTag,
                    "network state monitoring unavailable: ${fallbackError.message}"
                )
            }
        }
    }

    private fun stopNetworkStateMonitoring() {
        val callback = networkStateCallback ?: return
        networkStateCallback = null
        try {
            connectivityManager.unregisterNetworkCallback(callback)
        } catch (_: Exception) {
        }
    }
}
