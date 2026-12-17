package com.vinbs.quanlybe

/**
 * Quỹ thời gian chơi. Chỉ trừ khi bé thật sự đang mở game/video; hết quỹ thì khoá cho tới khi
 * [refill] được gọi (làm xong bài tập hoặc bố mẹ cho phép).
 */
class PlayBudget(
    sessionMs: Long,
    remainingMs: Long,
    day: Long,
) {
    var sessionMs: Long = sessionMs
        private set
    var remainingMs: Long = remainingMs.coerceIn(0, sessionMs)
        private set
    var day: Long = day
        private set

    val locked: Boolean get() = remainingMs <= 0

    /** Trả về true nếu lần trừ này vừa vượt qua mốc cảnh báo "sắp hết giờ". */
    fun spend(deltaMs: Long): Boolean {
        if (deltaMs <= 0 || locked) return false
        val before = remainingMs
        remainingMs = (remainingMs - deltaMs).coerceAtLeast(0)
        return before > WARN_MS && remainingMs in 1..WARN_MS
    }

    /**
     * Sang ngày mới thì được quỹ mới. Chỉ chấp nhận ngày tăng lên, để việc chỉnh lùi đồng hồ rồi
     * chỉnh lại không sinh thêm giờ chơi.
     */
    fun rollTo(today: Long): Boolean {
        if (today <= day) return false
        day = today
        remainingMs = sessionMs
        return true
    }

    fun refill() {
        remainingMs = sessionMs
    }

    /** Đổi độ dài mỗi lượt chơi. Đang khoá thì vẫn khoá. */
    fun resize(newSessionMs: Long) {
        if (newSessionMs == sessionMs) return
        val wasLocked = locked
        sessionMs = newSessionMs
        remainingMs = if (wasLocked) 0 else newSessionMs
    }

    companion object {
        const val WARN_MS = 60_000L
    }
}
