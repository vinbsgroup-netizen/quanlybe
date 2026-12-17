package com.vinbs.quanlybe

/**
 * Theo dõi những màn hình (activity) đang hiện trước mặt bé, dựa trên dòng sự kiện UsageEvents.
 *
 * Android 10+ cho phép nhiều activity cùng "resumed" khi chia đôi màn hình, nên phải giữ một tập
 * thay vì chỉ nhớ ứng dụng mở gần nhất.
 */
class ForegroundTracker {

    data class Screen(val packageName: String, val className: String)

    private class State(var resumed: Boolean = false, var awaitingStop: Boolean = false)

    private val states = HashMap<Screen, State>()

    fun onEvent(type: Int, packageName: String, className: String?) {
        val screen = Screen(packageName, className ?: "")
        when (type) {
            RESUMED -> states.getOrPut(screen) { State() }.resumed = true

            PAUSED -> states[screen]?.let {
                it.resumed = false
                it.awaitingStop = true
            }

            // STOPPED thường theo sau PAUSED. Nếu đến mà không có PAUSED trước đó thì ứng dụng đã bị
            // đóng đột ngột, lúc đó mới coi là rời màn hình. Phân biệt như vậy để không xoá nhầm khi
            // ứng dụng mở chồng hai màn hình cùng tên lớp.
            STOPPED -> states[screen]?.let {
                if (it.awaitingStop) it.awaitingStop = false else it.resumed = false
                if (!it.resumed) states.remove(screen)
            }

            SHUTDOWN, STARTUP -> states.clear()
        }
    }

    fun resumed(): List<Screen> = states.filterValues { it.resumed }.keys.toList()

    companion object {
        // Trùng giá trị với UsageEvents.Event; khai báo lại để lớp này chạy được trong unit test.
        const val RESUMED = 1
        const val PAUSED = 2
        const val STOPPED = 23
        const val SHUTDOWN = 26
        const val STARTUP = 27
    }
}
