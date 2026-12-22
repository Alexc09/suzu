package dev.musicplayer.music_player.sound

import android.content.Context
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

@RunWith(RobolectricTestRunner::class)
class SongLoudnessStoreTest {
    private val prefs = RuntimeEnvironment.getApplication().getSharedPreferences("test", Context.MODE_PRIVATE)
    private val store = PrefsSongLoudnessStore(prefs)

    @Test
    fun aRestoredBackupsLoudnessIsReadLikeTheJobsOwn() {
        store.saveMeasured(1L, -12.0)
        store.saveAllMeasured(mapOf(2L to -9.5, 3L to -14.25))

        assertEquals(-12.0, store.measuredLufs(1L)!!, 1e-6)
        assertEquals(-9.5, store.measuredLufs(2L)!!, 1e-6)
        assertEquals(-14.25, store.measuredLufs(3L)!!, 1e-6)
        assertNull(store.measuredLufs(4L))
    }

    @Test
    fun aLoudnessThatNoLongerHoldsIsForgotten() {
        store.saveAllMeasured(mapOf(1L to -12.0, 2L to -9.5))
        store.saveAllMeasured(mapOf(1L to Double.NaN))

        assertNull(store.measuredLufs(1L))
        assertEquals(-9.5, store.measuredLufs(2L)!!, 1e-6)
    }

    @Test
    fun aListenerHearsWhichSongWasSavedUntilItIsRemoved() {
        val saved = mutableListOf<Long?>()
        val listener: (Long?) -> Unit = { saved += it }
        store.addSaveListener(listener)
        store.saveMeasured(1L, -12.0)
        store.saveAllMeasured(mapOf(2L to -9.5))
        assertEquals(listOf(1L, null), saved)

        store.removeSaveListener(listener)
        store.saveMeasured(1L, null)
        assertEquals(listOf(1L, null), saved)
    }
}
