package app.cajui.home

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Quem pode ler o número: só o launcher do dono, pelo nome exato do pacote. */
class LauncherSnapshotProviderTest {

    @Test
    fun `the launcher is the only allowed caller`() {
        assertEquals(setOf("dev.marcos.launcher"), LauncherSnapshotProvider.ALLOWED_CALLERS)
        assertTrue(LauncherSnapshotProvider.isAllowedCaller("dev.marcos.launcher"))
    }

    @Test
    fun `an unknown caller is refused`() {
        assertFalse(LauncherSnapshotProvider.isAllowedCaller(null))
        assertFalse(LauncherSnapshotProvider.isAllowedCaller(""))
        assertFalse(LauncherSnapshotProvider.isAllowedCaller("com.other.app"))
    }

    @Test
    fun `a look-alike package is refused`() {
        assertFalse(LauncherSnapshotProvider.isAllowedCaller("dev.marcos.launcher.evil"))
        assertFalse(LauncherSnapshotProvider.isAllowedCaller("dev.marcos"))
        assertFalse(LauncherSnapshotProvider.isAllowedCaller("DEV.MARCOS.LAUNCHER"))
        assertFalse(LauncherSnapshotProvider.isAllowedCaller(" dev.marcos.launcher"))
    }
}
