package dev.musicplayer.music_player.sound

import androidx.media3.common.C
import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs
import kotlin.random.Random

class SoundAudioProcessorTest {
    private val flat = DefaultOutputSounds.flat.copy(isPreampAuto = false, preampDb = 0.0)
    private val rate = 44_100

    @Test
    fun `a +6 dB peak at 1 kHz is +6 dB at 1 kHz and about 0 dB at 100 Hz and 10 kHz`() {
        val sound = flat.copy(points = listOf(EqPoint(1000.0, 6.0, 1.0)))
        assertEquals(6.0, gainThrough(sound, 1000.0), 0.1)
        assertEquals(0.0, gainThrough(sound, 100.0), 0.15)
        assertEquals(0.0, gainThrough(sound, 10_000.0), 0.15)
    }

    @Test
    fun `a +6 dB bass shelf is about +6 dB at 30 Hz and 0 dB at 5 kHz`() {
        val sound = flat.copy(bassDb = 6.0)
        assertEquals(5.95, gainThrough(sound, 30.0), 0.1)
        assertEquals(0.0, gainThrough(sound, 5000.0), 0.05)
    }

    @Test
    fun `auto preamp keeps the boosted frequency at its old level`() {
        val sound = flat.copy(bassDb = 6.0, isPreampAuto = true)
        assertEquals(-0.05, gainThrough(sound, 30.0), 0.1) // +5.95 shelf, -6.0 preamp
    }

    @Test
    fun `equalizer off leaves 16-bit sound exactly as it was`() {
        val processor = SoundAudioProcessor(SoundChainSpec.of(flat.copy(isEqOn = false, bassDb = 9.0)))
        val harness = ProcessorHarness(processor, encoding = C.ENCODING_PCM_16BIT)
        val random = Random(3)
        val input = FloatArray(rate * 2) { (random.nextInt(65_536) - 32_768).toFloat() }
        input[0] = -32_768f
        input[1] = 32_767f
        harness.feed(input)
        val output = harness.finish()
        assertEquals(input.size, output.size)
        for (i in input.indices) assertEquals(input[i] / 32_768f, output[i], 0f)
    }

    @Test
    fun `a sample that is no number is silence and the song goes on`() {
        for (bad in listOf(Float.NaN, Float.POSITIVE_INFINITY, Float.NEGATIVE_INFINITY)) {
            for (sound in listOf(flat.copy(isEqOn = false), flat.copy(bassDb = 6.0))) {
                val input = ProcessorHarness.sine(1000.0, 0.25, 1.0)
                input[2000] = bad
                val harness = ProcessorHarness(SoundAudioProcessor(SoundChainSpec.of(sound)))
                harness.feed(input)
                val output = harness.finish()
                assertTrue("$bad", output.all { it.isFinite() })
                assertEquals(-15.05, ProcessorHarness.rmsDb(output, 20_000, 40_000), 0.2)
            }
        }
    }

    @Test
    fun `a boosted full-scale sound never passes 0 dBFS`() {
        val sound = flat.copy(isPreampAuto = false, preampDb = 10.0, bassDb = 12.0, points = listOf(EqPoint(3000.0, 12.0, 0.5)))
        val harness = ProcessorHarness(SoundAudioProcessor(SoundChainSpec.of(sound)))
        val random = Random(11)
        harness.feed(FloatArray(rate * 4) { (random.nextDouble() * 2 - 1).toFloat() })
        harness.feed(ProcessorHarness.sine(60.0, 1.0, 1.0))
        val output = harness.finish()
        assertTrue(output.all { abs(it) <= 1f })
        assertTrue(output.any { abs(it) > 0.95f })
    }

    @Test
    fun `a preamp change mid-song glides instead of jumping`() {
        val output = playWithChange(
            flat,
            flat.copy(preampDb = -12.0),
            ProcessorHarness.sine(SWITCH_AT_PEAK_HZ, 0.5, 1.0),
        )
        // A 200 Hz sine of amplitude 0.5 moves at most 0.5 · 2π · 200 / 44100 ≈ 0.0142 per
        // sample; an instant -12 dB step at a peak would jump by about 0.37.
        assertTrue("biggest step ${biggestStep(output)}", biggestStep(output) < 0.016)
        val frames = output.size / 2
        assertEquals(-12.0, ProcessorHarness.rmsDb(output, frames - 15_000, frames - 1000) - ProcessorHarness.rmsDb(output, 1000, 15_000), 0.05)
    }

    @Test
    fun `a curve change mid-song crossfades instead of switching at once`() {
        val boost = flat.copy(points = listOf(EqPoint(200.0, 6.0, 1.0)))
        val cut = flat.copy(points = listOf(EqPoint(200.0, -6.0, 1.0)))
        val output = playWithChange(boost, cut, ProcessorHarness.sine(SWITCH_AT_PEAK_HZ, 0.3, 1.0))
        // How sharply the wave bends (second difference): a 200 Hz sine of amplitude 0.6 bends at
        // most 0.6 · (2π · 200 / 44100)² ≈ 0.0005 per sample. Switching the filter at once bends it
        // about 0.03 in one sample.
        var sharpestBend = 0.0
        for (frame in 2 until output.size / 2) {
            val bend = output[frame * 2] - 2 * output[(frame - 1) * 2] + output[(frame - 2) * 2]
            sharpestBend = maxOf(sharpestBend, abs(bend).toDouble())
        }
        assertTrue("sharpest bend $sharpestBend", sharpestBend < 0.003)
        val frames = output.size / 2
        assertEquals(-12.0, ProcessorHarness.rmsDb(output, frames - 15_000, frames - 1000) - ProcessorHarness.rmsDb(output, 1000, 15_000), 0.1)
    }

    @Test
    fun `levelling turns a song with a tag to the target`() {
        val processor = SoundAudioProcessor(SoundChainSpec.of(flat.copy(isLevellingOn = true, targetLufs = -14.0)))
        val harness = ProcessorHarness(processor)
        processor.onSongPlaying(StreamSong(5L, SongLoudness(-20.0, LoudnessSource.TAG)))
        val signal = ProcessorHarness.sine(500.0, 0.1, 0.5)
        harness.feed(signal)
        val output = harness.finish()
        val frames = output.size / 2
        assertEquals(6.0, ProcessorHarness.rmsDb(output, frames / 2, frames - 100) - ProcessorHarness.rmsDb(signal, frames / 2, frames - 100), 0.05)
    }

    @Test
    fun `the service's playing song refines the same song but never replaces another`() {
        val logged = ArrayList<String>()
        val processor = SoundAudioProcessor(SoundChainSpec.UNCHANGED, log = { logged.add(it) })
        processor.onSongPlaying(StreamSong(1L, SongLoudness(-10.0, LoudnessSource.MEASURED)))
        processor.onSongPlaying(StreamSong(1L, SongLoudness(-9.0, LoudnessSource.TAG)))
        processor.onSongPlaying(StreamSong(2L, SongLoudness(-5.0, LoudnessSource.TAG)))
        ProcessorHarness(processor).apply {
            feed(FloatArray(20))
            finish()
        }
        assertEquals(listOf("song 1: loudness -9.0 LUFS (tag), levelling off, gain 0.0 dB"), logged)
    }

    @Test
    fun `a stream start names the song, and the service's older song is then ignored`() {
        val logged = ArrayList<String>()
        val streamSong = StreamSong(2L, SongLoudness(-8.0, LoudnessSource.MEASURED))
        val processor = SoundAudioProcessor(
            SoundChainSpec.of(flat.copy(isLevellingOn = true)),
            streamSongOf = { streamSong },
            log = { logged.add(it) },
        )
        val harness = ProcessorHarness(processor)
        processor.onSongPlaying(StreamSong(1L, SongLoudness(-20.0, LoudnessSource.TAG)))
        harness.feed(FloatArray(20))
        harness.finish()
        assertEquals(listOf("song 2: loudness -8.0 LUFS (measured), levelling on, gain -6.0 dB"), logged)
    }

    private companion object {
        /**
         * 200.5 Hz runs 100.25 cycles in the first half second, so the change lands on a peak of
         * the wave, where a jump would be largest (at a zero crossing it would hide).
         */
        const val SWITCH_AT_PEAK_HZ = 200.5
    }

    /** Plays [signal] with [before], switching to [after] halfway (mid-buffer for the processor). */
    private fun playWithChange(before: OutputSound, after: OutputSound, signal: FloatArray): FloatArray {
        val processor = SoundAudioProcessor(SoundChainSpec.of(before))
        val harness = ProcessorHarness(processor)
        val half = signal.size / 2
        harness.feed(signal.copyOfRange(0, half), framesPerBlock = 1000)
        processor.setSpec(SoundChainSpec.of(after))
        harness.feed(signal.copyOfRange(half, signal.size), framesPerBlock = 1000)
        return harness.finish()
    }

    /** The biggest sample-to-sample change on channel 0. */
    private fun biggestStep(output: FloatArray): Double {
        var biggest = 0.0
        for (frame in 1 until output.size / 2) biggest = maxOf(biggest, abs(output[frame * 2] - output[(frame - 1) * 2]).toDouble())
        return biggest
    }

    /** The processor's gain at [frequencyHz] in dB, measured with a sine after it settles. */
    private fun gainThrough(sound: OutputSound, frequencyHz: Double): Double {
        val harness = ProcessorHarness(SoundAudioProcessor(SoundChainSpec.of(sound)))
        val signal = ProcessorHarness.sine(frequencyHz, 0.25, 1.0)
        harness.feed(signal)
        val output = harness.finish()
        val frames = signal.size / 2
        // Whole periods of the slowest test tone (30 Hz) in the second half.
        val from = frames / 2
        val to = from + (rate / 30) * 10
        return ProcessorHarness.rmsDb(output, from, to) - ProcessorHarness.rmsDb(signal, from, to)
    }
}
