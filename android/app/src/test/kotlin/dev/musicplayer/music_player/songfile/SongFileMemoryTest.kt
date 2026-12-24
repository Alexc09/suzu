package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.SongFileSounds.RATE_HZ
import dev.musicplayer.music_player.songfile.SongFileSounds.stereoSong
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** A long song goes through in pieces: it must not pile up in memory. */
class SongFileMemoryTest {
    private class CountingSink : SongSoundSink {
        var frames = 0L

        override fun start(sampleRateHz: Int, channels: Int) = Unit

        override fun write(samples: FloatArray, frames: Int) {
            this.frames += frames
        }
    }

    private fun heapBytes(): Long {
        repeat(3) { System.gc() }
        return Runtime.getRuntime().run { totalMemory() - freeMemory() }
    }

    /** By reflection: the Mac's Java has it, the Android classes that tests are compiled against do not. */
    private fun directBytes(): Long {
        val bean = Class.forName("java.lang.management.BufferPoolMXBean")
        val pools = Class.forName("java.lang.management.ManagementFactory").getMethod("getPlatformMXBeans", Class::class.java).invoke(null, bean) as List<*>
        val direct = pools.first { bean.getMethod("getName").invoke(it) == "direct" }
        return bean.getMethod("getMemoryUsed").invoke(direct) as Long
    }

    @Test
    fun `an hour needs no more memory than its first minute`() {
        val second = stereoSong(1.0)
        val sound = SongFileSound(EffectTargets(reverb = 0.5f), PlaybackParameters(0.8f, 0.8f), bpm = 120.0)
        val sink = CountingSink()
        var heapAtStart = 0L
        var directAtStart = 0L
        var heapGrowth = 0L
        var directGrowth = 0L
        val startedNs = System.nanoTime()
        SongFilePipeline(sound) { EchoEngine() }.run(
            { onPiece ->
                for (played in 0 until SONG_SECONDS) {
                    if (played == 60) {
                        heapAtStart = heapBytes()
                        directAtStart = directBytes()
                    }
                    onPiece(SoundPiece(second, RATE_HZ, 2, RATE_HZ))
                }
                heapGrowth = heapBytes() - heapAtStart
                directGrowth = directBytes() - directAtStart
            },
            sink,
        )
        println("$SONG_SECONDS s of song in ${(System.nanoTime() - startedNs) / 1_000_000} ms; heap $heapAtStart +$heapGrowth, direct $directAtStart +$directGrowth bytes")
        assertEquals(SONG_SECONDS / 0.8, sink.frames.toDouble() / RATE_HZ, SongFileTailLength.MOST_SECONDS + 1)
        // One minute of this song is 21 MB.
        assertTrue("the heap grew by $heapGrowth bytes", heapGrowth < 2_000_000)
        assertTrue("direct memory grew by $directGrowth bytes", directGrowth < 2_000_000)
    }

    private companion object {
        const val SONG_SECONDS = 3_600
    }
}
