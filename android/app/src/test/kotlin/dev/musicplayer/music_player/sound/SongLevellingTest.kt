package dev.musicplayer.music_player.sound

import org.junit.Assert.assertEquals
import org.junit.Test

class SongLevellingTest {
    @Test
    fun `a tag beats a measurement, which beats the assumed loudness`() {
        assertEquals(SongLoudness(-10.68, LoudnessSource.TAG), SongLevelling.loudnessOf(-7.32, -9.0).rounded())
        assertEquals(SongLoudness(-9.0, LoudnessSource.MEASURED), SongLevelling.loudnessOf(null, -9.0))
        assertEquals(SongLoudness(-14.0, LoudnessSource.ASSUMED), SongLevelling.loudnessOf(null, null))
    }

    @Test
    fun `gain brings the song to the target`() {
        assertEquals(-4.0, SongLevelling.gainDb(true, -14.0, SongLoudness(-10.0, LoudnessSource.MEASURED)), 1e-9)
        assertEquals(3.0, SongLevelling.gainDb(true, -11.0, SongLoudness(-14.0, LoudnessSource.ASSUMED)), 1e-9)
    }

    @Test
    fun `gain is clamped to -20 and +10 dB`() {
        assertEquals(10.0, SongLevelling.gainDb(true, -11.0, SongLoudness(-40.0, LoudnessSource.MEASURED)), 0.0)
        assertEquals(-20.0, SongLevelling.gainDb(true, -18.0, SongLoudness(5.0, LoudnessSource.TAG)), 0.0)
    }

    @Test
    fun `levelling off means no gain`() {
        assertEquals(0.0, SongLevelling.gainDb(false, -14.0, SongLoudness(-30.0, LoudnessSource.MEASURED)), 0.0)
    }

    @Test
    fun `the missing part is what the limits leave out`() {
        val soft = SongLoudness(-27.3, LoudnessSource.MEASURED)
        assertEquals(3.3, SongLevelling.missingDb(true, -14.0, soft), 1e-9)
        assertEquals(0.0, SongLevelling.missingDb(false, -14.0, soft), 0.0)
        assertEquals(0.0, SongLevelling.missingDb(true, -14.0, SongLoudness(-22.5, LoudnessSource.MEASURED)), 1e-9)
        assertEquals(-3.0, SongLevelling.missingDb(true, -18.0, SongLoudness(5.0, LoudnessSource.TAG)), 1e-9)
    }

    @Test
    fun `the lookup reads the measurement only for untagged songs it knows`() {
        val store = object : SongLoudnessStore {
            override fun measuredLufs(mediaStoreId: Long): Double? = if (mediaStoreId == 70L) -8.5 else null
            override fun saveMeasured(mediaStoreId: Long, lufs: Double?) = error("not used")
            override fun saveAllMeasured(lufsByMediaStoreId: Map<Long, Double?>) = error("not used")
            override fun addSaveListener(listener: (Long?) -> Unit) = error("not used")
            override fun removeSaveListener(listener: (Long?) -> Unit) = error("not used")
        }
        val lookup = SongLoudnessLookup(mapOf(7L to 70L, 8L to 80L)::get, store)
        assertEquals(SongLoudness(-8.5, LoudnessSource.MEASURED), lookup.loudnessOf(7L, null))
        assertEquals(LoudnessSource.TAG, lookup.loudnessOf(7L, -3.0).source)
        assertEquals(LoudnessSource.ASSUMED, lookup.loudnessOf(8L, null).source)
        assertEquals(LoudnessSource.ASSUMED, lookup.loudnessOf(9L, null).source)
    }

    private fun SongLoudness.rounded() = copy(lufs = Math.round(lufs * 100) / 100.0)
}
