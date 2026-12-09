package dev.musicplayer.music_player.sound

import android.content.Context
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

@RunWith(RobolectricTestRunner::class)
class SongTempoStoreTest {
    private val prefs = RuntimeEnvironment.getApplication().getSharedPreferences("tempo_test", Context.MODE_PRIVATE)
    private val store = SongTempoStore(prefs)
    private val badTempos = listOf(Double.NaN, Double.POSITIVE_INFINITY, 0.0, 1e-40, 1e-6, -120.0, 1e30)

    @Test
    fun newTemposReplaceTheOldOnes() {
        store.replaceAll(mapOf(1L to 120.5, 2L to 90.0))
        store.replaceAll(mapOf(2L to 91.0))
        assertNull(store.bpm(1L))
        assertEquals(91.0, store.bpm(2L)!!, 1e-6)
    }

    @Test
    fun aNumberThatIsNoTempoIsNeitherSavedNorRead() {
        for (bad in badTempos) {
            store.replaceAll(mapOf(1L to bad, 2L to 100.0))
            assertEquals("$bad", setOf("2"), prefs.all.keys)
            prefs.edit().putFloat("1", bad.toFloat()).commit()
            assertNull("$bad", store.bpm(1L))
        }
    }
}
