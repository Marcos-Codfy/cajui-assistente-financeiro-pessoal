package app.cajui.notifications

import app.cajui.notifications.ListenerPolicy.Step
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Quando religar o leitor e quando avisar que ele parou (BL-152). */
class ListenerPolicyTest {

    private val t0 = 1_000_000_000L

    private fun next(
        granted: Boolean = true,
        answering: Boolean = false,
        triedAt: Long = 0L,
        now: Long = t0,
        insist: Boolean = false,
    ) = ListenerPolicy.next(granted, answering, triedAt, now, insist)

    @Test
    fun `leitor que responde fica em paz, mesmo com Religar tocado`() {
        assertEquals(Step.NONE, next(answering = true))
        assertEquals(Step.NONE, next(answering = true, insist = true))
        assertEquals(Step.NONE, next(answering = true, triedAt = 1L))
    }

    @Test
    fun `sem o acesso da pessoa nada se religa`() {
        assertEquals(Step.NONE, next(granted = false))
        assertEquals(Step.NONE, next(granted = false, insist = true))
    }

    @Test
    fun `na primeira vez só pede, e obriga quando o pedido não valeu`() {
        assertEquals(Step.ASK, next())
        val limit = t0 + ListenerPolicy.HARD_AFTER_MS
        assertEquals(Step.ASK, next(triedAt = t0, now = limit - 1))
        assertEquals(Step.FORCE, next(triedAt = t0, now = limit))
    }

    @Test
    fun `Religar na tela obriga na hora`() {
        assertEquals(Step.FORCE, next(insist = true))
        assertEquals(Step.FORCE, next(triedAt = t0, now = t0 + 1, insist = true))
    }

    @Test
    fun `relógio atrasado não deixa o leitor parado para sempre`() {
        assertEquals(Step.FORCE, next(triedAt = t0, now = t0 - 86_400_000L))
    }

    @Test
    fun `avisa uma vez por parada, e só depois de obrigar também falhar`() {
        val limit = t0 + ListenerPolicy.WARN_AFTER_MS
        assertFalse(ListenerPolicy.shouldWarn(t0, warned = false, now = limit - 1))
        assertTrue(ListenerPolicy.shouldWarn(t0, warned = false, now = limit))
        assertFalse(ListenerPolicy.shouldWarn(t0, warned = true, now = limit * 2))
        assertTrue(ListenerPolicy.WARN_AFTER_MS > 15 * 60 * 1000L)
    }

    @Test
    fun `sem parada em curso não há aviso`() {
        assertFalse(ListenerPolicy.shouldWarn(0L, warned = false, now = t0))
    }
}
