package com.vinbs.quanlybe

import android.Manifest
import android.app.AppOpsManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate

/**
 * Trạng thái dùng chung giữa dịch vụ giám sát và giao diện. Hai bên chạy cùng tiến trình và chỉ
 * truy cập từ luồng chính, nên không cần khoá đồng bộ.
 */
class Guard private constructor(private val context: Context) {

    val store = GuardStore(context)
    val link = DeviceLink(context)
    val catalog = AppCatalog(context, store)
    val budget: PlayBudget = store.loadBudget(today())

    private var usage = store.loadUsage(budget.day)
    private var locks = store.loadLocks(budget.day)
    private var results = store.loadResults(budget.day)
    private var questions = store.loadQuestions(budget.day)
    private var settingsAllowedUntil = 0L

    /** Chỉ giám sát khi máy đã thiết lập xong và tài khoản quản trị đã kích hoạt. */
    val active: Boolean get() = store.ready && link.linked && link.config.active

    val settingsAllowed: Boolean
        get() = SystemClock.elapsedRealtime() < settingsAllowedUntil

    /** Bố mẹ đang xem màn hình máy này, và máy chụp được màn hình. */
    val screenWatched: Boolean get() = link.watching && ScreenReader.enabled == true

    /** Chụp màn hình rồi gửi cho bố mẹ, nếu bố mẹ đang xem. [app] là tên ứng dụng bé đang mở. */
    fun sendScreen(app: String?) {
        if (!screenWatched) return
        ScreenReader.capture { jpeg -> if (jpeg != null) link.sendScreen(jpeg, app) }
    }

    private val locator = Locator(context)

    /** Bố mẹ đang xem vị trí máy này, và máy có quyền vị trí. */
    val locateActive: Boolean get() = link.locating && locator.hasPermission

    /** Bắt đầu hoặc dừng lấy vị trí cho khớp với việc bố mẹ có đang xem hay không. */
    fun refreshLocating() {
        if (locateActive && !locator.listening) {
            locator.start { location ->
                link.sendLocation(location.latitude, location.longitude, accuracyOf(location)) {
                    if (!locateActive) locator.stop()
                }
            }
        } else if (!locateActive && locator.listening) {
            locator.stop()
        }
    }

    fun stopLocating() = locator.stop()

    /** Đã có quyền vị trí: để dịch vụ khai đúng loại foreground service khi khởi động. */
    val canLocate: Boolean get() = locator.hasPermission

    private fun accuracyOf(location: android.location.Location): Float? =
        if (location.hasAccuracy()) location.accuracy else null

    fun rollDay() {
        if (budget.rollTo(today())) {
            usage = HashMap()
            locks = 0
            results = HashMap()
            questions = ArrayList()
            persist()
            store.saveResults(results)
            store.saveQuestions(questions)
        }
    }

    /** Trừ giờ chơi cho ứng dụng [packageName]. Trả về true nếu vừa chạm mốc cảnh báo. */
    fun spend(packageName: String, deltaMs: Long): Boolean {
        if (budget.locked) return false
        usage[packageName] = (usage[packageName] ?: 0) + deltaMs
        val warn = budget.spend(deltaMs)
        if (budget.locked) {
            locks++
            persist()
        }
        return warn
    }

    fun grantSession() {
        budget.refill()
        persist()
        // Để máy của bố mẹ thấy ngay là bé đã làm bài xong và hết bị khoá.
        sync()
    }

    /** Ghi lại câu hỏi vừa hiện cho bé, để tài khoản quản trị xem được. */
    fun recordQuestion(kind: String, text: String, solution: String) {
        rollDay()
        questions.add(
            JSONObject()
                .put("at", System.currentTimeMillis())
                .put("kind", kind)
                .put("text", text.take(MAX_TEXT))
                .put("solution", solution.take(MAX_TEXT)),
        )
        if (questions.size > MAX_QUESTIONS) questions.removeAt(0)
        store.saveQuestions(questions)
        sync()
    }

    /** Ghi câu trả lời cho câu hỏi mới nhất. */
    fun recordResult(kind: String, correct: Boolean, given: String?) {
        rollDay()
        val (right, wrong) = results[kind] ?: (0 to 0)
        results[kind] = if (correct) right + 1 to wrong else right to wrong + 1
        store.saveResults(results)
        questions.lastOrNull()?.put("correct", correct)?.put("given", given?.take(MAX_TEXT))
        store.saveQuestions(questions)
        sync()
    }

    /** Gửi báo cáo lên máy chủ rồi áp dụng những gì tài khoản quản trị vừa thay đổi. */
    fun sync(done: () -> Unit = {}) {
        link.sync(report()) {
            applyConfig()
            done()
        }
    }

    fun link(server: String, code: String, done: (error: String?) -> Unit) {
        link.link(server, code) { error ->
            if (error == null) {
                // Những lượt cho chơi thêm trước khi liên kết không áp dụng cho máy này.
                store.appliedGrants = link.config.grants
                applyConfig()
            }
            done(error)
        }
    }

    fun unlink() {
        link.unlink()
        applyConfig()
    }

    private fun applyConfig() {
        val config = link.config
        val active = link.linked && config.active
        if (link.linked) budget.resize(config.sessionMinutes * 60_000L)
        // Vừa được kích hoạt, hoặc bố mẹ vừa cho chơi thêm: bé có một lượt chơi mới.
        val granted = link.linked && config.grants != store.appliedGrants
        if ((active && !store.appliedActive) || granted) budget.refill()
        if (granted) store.appliedGrants = config.grants
        store.appliedActive = active
        refreshLocating()
        persist()
        syncService()
    }

    fun allowSettings() {
        settingsAllowedUntil = SystemClock.elapsedRealtime() + SETTINGS_WINDOW_MS
    }

    fun configure(ready: Boolean?, guardSettings: Boolean?) {
        ready?.let { store.ready = it }
        guardSettings?.let { store.guardSettings = it }
        syncService()
    }

    fun persist() {
        store.saveBudget(budget)
        store.saveUsage(budget.day, usage, locks)
    }

    fun syncService() {
        // Chưa kích hoạt thì dịch vụ vẫn chạy, nhưng chỉ để chờ lệnh từ tài khoản quản trị.
        val wanted = store.ready && link.linked
        // Android 12+ có thể báo lỗi khi khởi động dịch vụ từ nền, nên đang chạy thì không gọi lại.
        if (wanted == GuardService.running) return
        val intent = Intent(context, GuardService::class.java)
        if (wanted) context.startForegroundService(intent) else context.stopService(intent)
    }

    fun status(): Map<String, Any?> {
        rollDay()
        val config = link.config
        return mapOf(
            "linked" to link.linked,
            "childName" to config.name,
            "syncedAt" to link.syncedAt,
            "active" to active,
            "locked" to (active && budget.locked),
            "remainingMs" to budget.remainingMs,
            "sessionMinutes" to config.sessionMinutes,
            "requiredCount" to config.requiredCount,
            "level" to config.level,
            "kinds" to config.kinds,
            "guardSettings" to store.guardSettings,
            "locksToday" to locks,
            "usageToday" to topUsage().map { (label, ms) -> mapOf("label" to label, "ms" to ms) },
            "results" to results.mapValues { listOf(it.value.first, it.value.second) },
            "permissions" to permissions(),
        )
    }

    /** Báo cáo cho tài khoản quản trị. Chỉ gồm số liệu của ngày hôm nay. */
    private fun report(): JSONObject {
        rollDay()
        val granted = permissions()
        return JSONObject()
            .put("locked", active && budget.locked)
            .put("remaining_ms", budget.remainingMs)
            .put("played_ms", usage.values.sum())
            .put("locks", locks)
            .put(
                "apps",
                JSONArray(
                    topUsage().take(MAX_REPORTED_APPS).map { (label, ms) ->
                        JSONObject().put("label", label.take(MAX_TEXT)).put("ms", ms)
                    },
                ),
            )
            .put("results", GuardStore.resultsJson(results))
            .put("questions", JSONArray(questions))
            .put("ready", store.ready && REQUIRED.all { granted[it] == true })
            .put("location", granted["location"] == true)
            .apply {
                // Máy cũ không có hai chức năng này thì bỏ trống, để bố mẹ biết là không làm được.
                ScreenReader.enabled?.let { put("screen", it) }
                WebFilter.active(context)?.let { put("web_filter", it) }
            }
    }

    private fun topUsage(): List<Pair<String, Long>> =
        usage.entries.sortedByDescending { it.value }.map { catalog.labelOf(it.key) to it.value }

    private fun permissions(): Map<String, Boolean> = mapOf(
        "usage" to hasUsageAccess(),
        "overlay" to Settings.canDrawOverlays(context),
        "notifications" to hasNotifications(),
        "battery" to ignoresBatteryLimits(),
        "admin" to isAdmin(),
        "location" to locator.hasPermission,
        "locationBackground" to locator.hasBackground,
    ) + listOfNotNull(
        // Chỉ có trên máy đủ mới: DNS riêng tư cần Android 9, chụp màn hình cần Android 11.
        if (WebFilter.supported) "webFilter" to (WebFilter.active(context) == true) else null,
        ScreenReader.enabled?.let { "screen" to it },
    )

    private fun hasUsageAccess(): Boolean {
        val ops = context.getSystemService(AppOpsManager::class.java)
        @Suppress("DEPRECATION")
        val mode = ops.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName,
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun hasNotifications(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED

    private fun ignoresBatteryLimits(): Boolean =
        context.getSystemService(PowerManager::class.java)
            .isIgnoringBatteryOptimizations(context.packageName)

    private fun isAdmin(): Boolean =
        context.getSystemService(DevicePolicyManager::class.java)
            .isAdminActive(ComponentName(context, AdminReceiver::class.java))

    companion object {
        /** Khoảng thời gian bố mẹ được vào Cài đặt sau khi nhập đúng PIN. */
        private const val SETTINGS_WINDOW_MS = 5 * 60_000L
        private const val MAX_REPORTED_APPS = 8
        private const val MAX_QUESTIONS = 30
        /** Máy chủ từ chối cả báo cáo nếu có mục dài hơn mức này. */
        private const val MAX_TEXT = 200
        private val REQUIRED = listOf("usage", "overlay")

        private var instance: Guard? = null

        fun get(context: Context): Guard =
            instance ?: Guard(context.applicationContext).also { instance = it }

        private fun today(): Long = LocalDate.now().toEpochDay()
    }
}
