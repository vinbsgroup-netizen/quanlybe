package com.vinbs.quanlybe

import com.vinbs.quanlybe.ForegroundTracker.Companion.PAUSED
import com.vinbs.quanlybe.ForegroundTracker.Companion.RESUMED
import com.vinbs.quanlybe.ForegroundTracker.Companion.SHUTDOWN
import com.vinbs.quanlybe.ForegroundTracker.Companion.STOPPED
import org.junit.Assert.assertEquals
import org.junit.Test

class ForegroundTrackerTest {
    private val tracker = ForegroundTracker()
    private fun packages() = tracker.resumed().map { it.packageName }.toSet()

    @Test
    fun `chuyen ung dung thi chi con ung dung moi`() {
        tracker.onEvent(RESUMED, "game", "Main")
        tracker.onEvent(PAUSED, "game", "Main")
        tracker.onEvent(RESUMED, "home", "Launcher")
        tracker.onEvent(STOPPED, "game", "Main")
        assertEquals(setOf("home"), packages())
    }

    @Test
    fun `chia doi man hinh thi thay ca hai`() {
        tracker.onEvent(RESUMED, "zalo", "Chat")
        tracker.onEvent(RESUMED, "youtube", "Watch")
        assertEquals(setOf("zalo", "youtube"), packages())
    }

    @Test
    fun `hai man hinh cung lop, man cu dung sau khi man moi hien`() {
        tracker.onEvent(RESUMED, "game", "Level")
        tracker.onEvent(PAUSED, "game", "Level")
        tracker.onEvent(RESUMED, "game", "Level")
        tracker.onEvent(STOPPED, "game", "Level")
        assertEquals(setOf("game"), packages())
    }

    @Test
    fun `ung dung bi dong dot ngot khong co PAUSED`() {
        tracker.onEvent(RESUMED, "game", "Main")
        tracker.onEvent(STOPPED, "game", "Main")
        assertEquals(emptySet<String>(), packages())
    }

    @Test
    fun `tat may thi xoa het`() {
        tracker.onEvent(RESUMED, "game", "Main")
        tracker.onEvent(SHUTDOWN, "android", null)
        assertEquals(emptySet<String>(), packages())
    }
}
