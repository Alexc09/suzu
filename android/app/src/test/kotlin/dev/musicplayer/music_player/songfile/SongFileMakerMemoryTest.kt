package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.MakerKit.Companion.PLAIN
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** A long song from its decoder to the finished file must not pile up in memory. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileMakerMemoryTest {
    private class CountingEncoder : SongEncoder {
        var frames = 0L

        override fun write(samples: FloatArray, frames: Int) {
            this.frames += frames
        }

        override fun finish() = Unit
        override fun close() = Unit
    }

    private fun heapBytes(): Long {
        repeat(3) { System.gc() }
        return Runtime.getRuntime().run { totalMemory() - freeMemory() }
    }

    private fun saveLongSong(rateHz: Int, seconds: Int) {
        val second = SongFileSounds.stereoSong(1.0, rateHz)
        val encoder = CountingEncoder()
        var newRateHz = 0
        var heapAtStart = 0L
        var heapGrowth = 0L
        val kit = MakerKit(MadeUpSong(second, rateHz = rateHz))
        kit.openEncoder = { _, _, fileRateHz, _, _ -> encoder.also { newRateHz = fileRateHz } }
        kit.lengthOnAndroidMs = { encoder.frames * 1_000 / newRateHz }
        kit.open = {
            object : OpenSong by kit.song {
                override fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) {
                    onLength(DeclaredLength(seconds.toLong() * rateHz, isExact = true))
                    val piece = SoundPiece(second, rateHz, 2, rateHz)
                    for (played in 0 until seconds) {
                        if (played == SECONDS_BEFORE_MEASURING) heapAtStart = heapBytes()
                        onPiece(piece)
                    }
                    heapGrowth = heapBytes() - heapAtStart
                }
            }
        }
        val startedNs = System.nanoTime()
        val outcome = kit.save(sound = PLAIN.copy(targets = EffectTargets(reverb = 0.5f)))
        println("$seconds s of song at $rateHz Hz in ${(System.nanoTime() - startedNs) / 1_000_000} ms; heap $heapAtStart +$heapGrowth bytes")
        assertTrue("$outcome", outcome is SongFileOutcome.Saved)
        assertEquals(seconds.toDouble(), encoder.frames.toDouble() / newRateHz, SongFileTailLength.MOST_SECONDS + 1)
        // One minute of this song is 21 MB at 44.1 kHz.
        assertTrue("the heap grew by $heapGrowth bytes", heapGrowth < 2_000_000)
    }

    @Test
    fun `an hour needs no more memory than its first minute`() = saveLongSong(rateHz = 44_100, seconds = 3_600)

    /** Fewer minutes: the resampler takes most of the time. */
    @Test
    fun `a long song at a new rate needs no more memory than its first minute`() = saveLongSong(rateHz = 22_050, seconds = 900)

    private companion object {
        const val SECONDS_BEFORE_MEASURING = 60
    }
}
