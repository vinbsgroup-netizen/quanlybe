package com.vinbs.quanlybe

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Base64
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

/**
 * Liên kết giữa máy này và một tài khoản con trên máy chủ. Bản cấu hình gần nhất được giữ lại trên
 * máy, nên mất mạng thì giám sát vẫn chạy như lần đồng bộ cuối.
 *
 * Mọi hàm gọi từ luồng chính; kết quả cũng trả về trên luồng chính.
 */
class DeviceLink(context: Context) {

    private val prefs = context.getSharedPreferences("link", Context.MODE_PRIVATE)
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var syncing = false
    private var sendingScreen = false
    private var sendingLocation = false

    /** Bố mẹ đang mở trang xem màn hình. Chỉ giữ trong bộ nhớ, máy chủ báo lại mỗi lần đồng bộ. */
    var watching = false
        private set

    /** Bố mẹ đang mở trang vị trí. Chỉ giữ trong bộ nhớ, máy chủ báo lại mỗi lần đồng bộ. */
    var locating = false
        private set

    var config = LinkConfig.parse(prefs.getString("config", null))
        private set

    val linked: Boolean get() = prefs.contains("token")

    /** Lần đồng bộ thành công gần nhất, tính bằng mili giây từ 1970. */
    val syncedAt: Long? get() = prefs.getLong("syncedAt", 0).takeIf { it > 0 }

    fun link(server: String, code: String, done: (error: String?) -> Unit) = worker.execute {
        val reply = send(
            server, "POST", "/device/link", null,
            JSONObject().put("code", code).put("platform", "android"),
        )
        main.post {
            val token = reply?.body?.optString("token").orEmpty()
            when {
                reply == null -> done(OFFLINE)
                reply.status == 200 && token.isNotEmpty() -> {
                    prefs.edit().putString("server", server).putString("token", token).apply()
                    save(reply.body)
                    done(null)
                }
                else -> done(reply.body.optString("message").ifEmpty { OFFLINE })
            }
        }
    }

    /** Gửi báo cáo và nhận cấu hình mới. Không tới được máy chủ thì giữ nguyên cấu hình cũ. */
    fun sync(report: JSONObject, done: () -> Unit) {
        val token = prefs.getString("token", null) ?: return done()
        if (syncing) return done()
        syncing = true
        val server = prefs.getString("server", null)!!
        worker.execute {
            val reply = send(server, "POST", "/device/sync", token, report)
            main.post {
                syncing = false
                // Trong lúc chờ mạng, máy có thể đã được gỡ hoặc liên kết sang tài khoản khác.
                if (prefs.getString("token", null) == token) {
                    if (reply?.status == 200) save(reply.body)
                    // Chỉ tin khi chính máy chủ nói vậy, không phải trang đăng nhập Wi-Fi nào đó.
                    if (reply?.status == 401 && reply.body.optString("code") == "unlinked") forget()
                }
                done()
            }
        }
    }

    /** Gửi ảnh màn hình. Máy chủ trả lời bố mẹ còn đang xem hay không. Đang gửi ảnh trước thì bỏ qua. */
    fun sendScreen(jpeg: ByteArray, app: String?) {
        val token = prefs.getString("token", null) ?: return
        if (sendingScreen) return
        sendingScreen = true
        val server = prefs.getString("server", null)!!
        val body = JSONObject().put("image", Base64.encodeToString(jpeg, Base64.NO_WRAP))
        if (app != null) body.put("app", app.take(MAX_LABEL))
        worker.execute {
            val reply = send(server, "POST", "/device/screen", token, body)
            main.post {
                sendingScreen = false
                if (reply?.status == 200 && prefs.getString("token", null) == token) {
                    watching = reply.body.optBoolean("watch")
                }
            }
        }
    }

    /** Gửi vị trí. Máy chủ trả lời bố mẹ còn đang xem hay không. Đang gửi điểm trước thì bỏ qua. */
    fun sendLocation(lat: Double, lng: Double, accuracy: Float?, done: () -> Unit = {}) {
        val token = prefs.getString("token", null) ?: return
        if (sendingLocation) return
        sendingLocation = true
        val server = prefs.getString("server", null)!!
        val body = JSONObject().put("lat", lat).put("lng", lng)
        if (accuracy != null) body.put("accuracy", accuracy.toDouble())
        worker.execute {
            val reply = send(server, "POST", "/device/location", token, body)
            main.post {
                sendingLocation = false
                if (reply?.status == 200 && prefs.getString("token", null) == token) {
                    locating = reply.body.optBoolean("locate")
                }
                done()
            }
        }
    }

    fun unlink() {
        val token = prefs.getString("token", null) ?: return
        val server = prefs.getString("server", null)!!
        forget()
        worker.execute { send(server, "DELETE", "/device", token, null) }
    }

    private fun save(body: JSONObject) {
        val child = body.optJSONObject("child") ?: return
        config = LinkConfig.parse(child.toString())
        watching = child.optBoolean("watch", false)
        locating = child.optBoolean("locate", false)
        prefs.edit()
            .putString("config", child.toString())
            .putLong("syncedAt", System.currentTimeMillis())
            .apply()
    }

    private fun forget() {
        prefs.edit().clear().apply()
        config = LinkConfig.parse(null)
        watching = false
        locating = false
    }

    private class Reply(val status: Int, val body: JSONObject)

    /** Trả về null nếu không tới được máy chủ. */
    private fun send(
        server: String, method: String, path: String, token: String?, body: JSONObject?,
    ): Reply? = try {
        val connection = URL("$server/api$path").openConnection() as HttpURLConnection
        try {
            connection.requestMethod = method
            connection.connectTimeout = TIMEOUT_MS
            connection.readTimeout = TIMEOUT_MS
            connection.setRequestProperty("Accept", "application/json")
            if (token != null) connection.setRequestProperty("Authorization", "Bearer $token")
            if (body != null) {
                connection.doOutput = true
                connection.setRequestProperty("Content-Type", "application/json")
                connection.outputStream.use { it.write(body.toString().toByteArray()) }
            }
            val status = connection.responseCode
            val stream = if (status < 400) connection.inputStream else connection.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            Reply(status, try { JSONObject(text) } catch (_: JSONException) { JSONObject() })
        } finally {
            connection.disconnect()
        }
    } catch (_: IOException) {
        null
    }

    private companion object {
        const val TIMEOUT_MS = 10_000
        const val MAX_LABEL = 200
        const val OFFLINE = "Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại nhé."
    }
}

/** Những gì tài khoản quản trị cài đặt cho tài khoản con này. */
data class LinkConfig(
    val name: String,
    val active: Boolean,
    val sessionMinutes: Int,
    val requiredCount: Int,
    val level: String,
    val kinds: List<String>,
    /** Tăng thêm một mỗi lần bố mẹ bấm cho chơi thêm. */
    val grants: Int,
) {
    companion object {
        fun parse(json: String?): LinkConfig {
            val o = JSONObject(json ?: "{}")
            val kinds = o.optJSONArray("kinds")
            return LinkConfig(
                name = o.optString("name"),
                active = o.optBoolean("active", false),
                sessionMinutes = o.optInt("session_minutes", 15),
                requiredCount = o.optInt("required_count", 3),
                level = o.optString("level", "grade1"),
                kinds = if (kinds == null) emptyList() else List(kinds.length(), kinds::getString),
                grants = o.optInt("grants", 0),
            )
        }
    }
}
