package com.vinbs.quanlybe

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PlayBudgetTest {
    private val minute = 60_000L
    private fun budget(remaining: Long = 15 * minute) = PlayBudget(15 * minute, remaining, day = 100)

    @Test
    fun `choi du 15 phut thi khoa, lam bai xong duoc 15 phut moi`() {
        val b = budget()
        repeat(15 * 60 - 1) { b.spend(1_000) }
        assertFalse(b.locked)
        b.spend(1_000)
        assertTrue(b.locked)
        b.refill()
        assertEquals(15 * minute, b.remainingMs)
    }

    @Test
    fun `chi canh bao mot lan khi con 1 phut`() {
        val b = budget()
        var warnings = 0
        repeat(15 * 60) { if (b.spend(1_000)) warnings++ }
        assertEquals(1, warnings)
    }

    @Test
    fun `ngay moi duoc quy moi`() {
        val b = budget(remaining = 0)
        assertTrue(b.rollTo(101))
        assertFalse(b.locked)
    }

    @Test
    fun `chinh lui ngay khong duoc them gio`() {
        val b = budget(remaining = 0)
        assertFalse(b.rollTo(99))
        assertFalse(b.rollTo(100))
        assertTrue(b.locked)
    }

    @Test
    fun `doi do dai luot choi khong mo khoa`() {
        val locked = budget(remaining = 0)
        locked.resize(30 * minute)
        assertTrue(locked.locked)

        val playing = budget(remaining = 5 * minute)
        playing.resize(10 * minute)
        assertEquals(10 * minute, playing.remainingMs)
    }
}
