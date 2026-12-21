package dev.musicplayer.music_player.trim

import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test

class WaveformCacheTest {
    private fun waveform() = Waveform(ByteArray(3), 23.2, 240_000)

    @Test
    fun aFileWrittenAgainIsReadAgain() {
        val cache = WaveformCache(maxSongs = 4)
        val stamp = SongFileStamp(7, 8_000_000, 1_766_300_000_123_456_789)
        val waveform = waveform()
        cache.put(stamp, waveform)
        assertSame(waveform, cache.get(stamp))
        // The same size written again a nanosecond later, or a new size at the same time.
        assertNull(cache.get(stamp.copy(modifiedNs = stamp.modifiedNs + 1)))
        assertNull(cache.get(stamp.copy(sizeBytes = stamp.sizeBytes - 1)))
        assertNull(cache.get(stamp.copy(mediaStoreId = 8)))
    }

    @Test
    fun aSongsNewerStampReplacesItsOlderOne() {
        val cache = WaveformCache(maxSongs = 4)
        val old = SongFileStamp(7, 8_000_000, 1)
        cache.put(old, waveform())
        val new = old.copy(sizeBytes = 6_000_000, modifiedNs = 2)
        cache.put(new, waveform())
        // Even if the file got its old size and time back (a restore), the old read is gone.
        assertNull(cache.get(old))
    }

    @Test
    fun keepsOnlyTheLastFewSongs() {
        val cache = WaveformCache(maxSongs = 2)
        val stamps = (1L..3L).map { SongFileStamp(it, 1000, 1) }
        val waveforms = stamps.map { waveform().also { w -> cache.put(it, w) } }
        assertNull(cache.get(stamps[0]))
        assertSame(waveforms[1], cache.get(stamps[1]))
        assertSame(waveforms[2], cache.get(stamps[2]))
    }
}
