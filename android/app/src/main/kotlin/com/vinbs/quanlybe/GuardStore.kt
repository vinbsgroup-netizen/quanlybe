package com.vinbs.quanlybe

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** Lưu trạng thái giám sát xuống máy, để khởi động lại điện thoại không làm mất lượt khoá. */
class GuardStore(context: Context) {

    private val prefs = context.getSharedPreferences("guard", Context.MODE_PRIVATE)

    /** Bố mẹ đã đặt PIN và cấp quyền xong trên máy này. */
    var ready: Boolean
        get() = prefs.getBoolean("enabled", false)
        set(v) = prefs.edit().putBoolean("enabled", v).apply()

    /** Trạng thái đã áp dụng lần trước, để nhận ra lúc máy chủ vừa thay đổi. */
    var appliedActive: Boolean
        get() = prefs.getBoolean("appliedActive", false)
        set(v) = prefs.edit().putBoolean("appliedActive", v).apply()

    var appliedGrants: Int
        get() = prefs.getInt("appliedGrants", 0)
        set(v) = prefs.edit().putInt("appliedGrants", v).apply()

    var guardSettings: Boolean
        get() = prefs.getBoolean("guardSettings", true)
        set(v) = prefs.edit().putBoolean("guardSettings", v).apply()

    fun loadBudget(today: Long): PlayBudget {
        val session = prefs.getLong("sessionMs", DEFAULT_SESSION_MS)
        return PlayBudget(
            sessionMs = session,
            remainingMs = prefs.getLong("remainingMs", session),
            day = prefs.getLong("day", today),
        )
    }

    fun saveBudget(budget: PlayBudget) {
        prefs.edit()
            .putLong("sessionMs", budget.sessionMs)
            .putLong("remainingMs", budget.remainingMs)
            .putLong("day", budget.day)
            .apply()
    }

    /** Lựa chọn thủ công của bố mẹ: gói ứng dụng -> có tính giờ hay không. */
    fun loadOverrides(): Map<String, Boolean> {
        val json = JSONObject(prefs.getString("overrides", null) ?: "{}")
        return json.keys().asSequence().associateWithTo(HashMap()) { json.getBoolean(it) }
    }

    fun saveOverrides(overrides: Map<String, Boolean>) {
        prefs.edit().putString("overrides", JSONObject(overrides).toString()).apply()
    }

    /** Số mili giây đã chơi trong ngày theo từng ứng dụng. Chỉ giữ ngày hiện tại. */
    fun loadUsage(day: Long): MutableMap<String, Long> {
        if (prefs.getLong("usageDay", -1) != day) return HashMap()
        val json = JSONObject(prefs.getString("usage", null) ?: "{}")
        return json.keys().asSequence().associateWithTo(HashMap()) { json.getLong(it) }
    }

    fun saveUsage(day: Long, usage: Map<String, Long>, locks: Int) {
        prefs.edit()
            .putLong("usageDay", day)
            .putString("usage", JSONObject(usage).toString())
            .putInt("locks", locks)
            .apply()
    }

    fun loadLocks(day: Long): Int =
        if (prefs.getLong("usageDay", -1) == day) prefs.getInt("locks", 0) else 0

    /** Kết quả làm bài trong ngày: dạng bài -> (số lần đúng, số lần sai). */
    fun loadResults(day: Long): MutableMap<String, Pair<Int, Int>> {
        if (prefs.getLong("usageDay", -1) != day) return HashMap()
        val json = JSONObject(prefs.getString("results", null) ?: "{}")
        return json.keys().asSequence().associateWithTo(HashMap()) {
            val pair = json.getJSONArray(it)
            pair.getInt(0) to pair.getInt(1)
        }
    }

    fun saveResults(results: Map<String, Pair<Int, Int>>) {
        prefs.edit().putString("results", resultsJson(results).toString()).apply()
    }

    /** Những câu hỏi vừa hiện cho bé trong ngày, cũ trước mới sau. */
    fun loadQuestions(day: Long): MutableList<JSONObject> {
        if (prefs.getLong("usageDay", -1) != day) return ArrayList()
        val json = JSONArray(prefs.getString("questions", null) ?: "[]")
        return MutableList(json.length(), json::getJSONObject)
    }

    fun saveQuestions(questions: List<JSONObject>) {
        prefs.edit().putString("questions", JSONArray(questions).toString()).apply()
    }

    companion object {
        fun resultsJson(results: Map<String, Pair<Int, Int>>): JSONObject =
            JSONObject(results.mapValues { JSONArray(listOf(it.value.first, it.value.second)) })

        const val DEFAULT_SESSION_MS = 15 * 60_000L
    }
}
