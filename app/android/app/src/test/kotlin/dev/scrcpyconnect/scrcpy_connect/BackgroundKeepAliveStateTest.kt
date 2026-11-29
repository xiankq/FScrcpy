package dev.scrcpyconnect.scrcpy_connect

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class BackgroundKeepAliveStateTest {
    // 防回归：小米从最近任务划掉后记为系统停止，以前进入应用时不再自动开启后台保持。
    @Test
    fun automaticEntryRestartsAfterSystemStop() {
        val persisted = mutableListOf<String?>()
        val state = BackgroundKeepAliveState(BackgroundKeepAliveState.SYSTEM) { persisted.add(it) }

        val accepted = state.request(value = true, automatic = true)

        assertTrue(accepted)
        assertTrue(state.requested)
        assertNull(state.stoppedReason)
        assertEquals(listOf<String?>(null), persisted)
    }

    @Test
    fun automaticEntryKeepsUserStopUntilUserReenables() {
        val state = BackgroundKeepAliveState(BackgroundKeepAliveState.USER)

        assertFalse(state.request(value = true, automatic = true))
        assertFalse(state.requested)
        assertEquals(BackgroundKeepAliveState.USER, state.stoppedReason)

        assertTrue(state.request(value = true, automatic = false))
        assertTrue(state.requested)
        assertNull(state.stoppedReason)
    }

    @Test
    fun systemDestroyWhileRequestedRecordsSystemStop() {
        val state = BackgroundKeepAliveState()
        state.request(value = true, automatic = false)
        state.started()

        var notified = false
        val replacement = state.destroyed { notified = true }

        assertFalse(replacement)
        assertTrue(notified)
        assertEquals(BackgroundKeepAliveState.SYSTEM, state.stoppedReason)
    }
}
