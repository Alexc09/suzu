package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Timeline
import androidx.media3.common.audio.AudioProcessor.StreamMetadata
import androidx.media3.common.util.UnstableApi
import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import kotlin.math.abs

/** "Soften loud parts", heard through the whole [SoundAudioProcessor]. */
@OptIn(UnstableApi::class)
class LoudPartSoftenerTest {
    private val worker = Executors.newSingleThreadScheduledExecutor()

    @After
    fun stopWorker() {
        worker.shutdownNow()
    }

    private val softening = DefaultOutputSounds.flat.copy(isSofteningOn = true, targetLufs = SofteningSounds.TARGET_LUFS)

    /** A song at the target already, so levelling leaves it and only softening is heard. */
    private val songAtTarget = StreamSong(1L, SongLoudness(SofteningSounds.TARGET_LUFS, LoudnessSource.MEASURED))

    private fun processor(sound: OutputSound = softening, song: StreamSong = songAtTarget) =
        SoundAudioProcessor(SoundChainSpec.of(sound), streamSongOf = { song })

    /** 1 kHz, about [lufs] loud on two channels (a sine of amplitude 1 on both is at about 0 LUFS). */
    private fun tone(lufs: Double, seconds: Double, channelCount: Int = 2, rate: Int = SofteningSounds.RATE) =
        ProcessorHarness.sine(1000.0, SoundAudioProcessor.decibelsToGain(lufs), seconds, rate, channelCount)

    private fun gainAtEndDb(output: FloatArray, input: FloatArray): Double {
        val frames = input.size / 2
        return ProcessorHarness.rmsDb(output, frames - 4_410, frames) - ProcessorHarness.rmsDb(input, frames - 4_410, frames)
    }

    @Test
    fun `a loud chorus comes down and the verse keeps its sound`() {
        // 60 s of verse and 20 s of chorus, 8 dB louder.
        val song = SofteningSounds.music(80.0) { if (it < 60) -8.0 else 0.0 }
        val without = SofteningSounds.play(song, isSofteningOn = false)
        val with = SofteningSounds.play(song, isSofteningOn = true)
        assertArrayEquals(without.copyOf(59 * SofteningSounds.RATE * 2), with.copyOf(59 * SofteningSounds.RATE * 2), 0f)
        val chorusChange = SofteningSounds.lufs(with, 63.0, 80.0) - SofteningSounds.lufs(without, 63.0, 80.0)
        assertTrue("chorus $chorusChange dB", chorusChange in -3.5..-2.0)
        // It stays the louder part.
        assertTrue(SofteningSounds.lufs(with, 63.0, 80.0) > SofteningSounds.TARGET_LUFS)
        val gains = SofteningSounds.gainsDb(without, with)
        assertTrue("${SofteningSounds.largestChangePerSecond(gains)} dB/s", SofteningSounds.largestChangePerSecond(gains) < 3.0)
        val inChorus = gains.copyOfRange(660, 795)
        assertTrue("pumps by ${inChorus.max() - inChorus.min()} dB", inChorus.max() - inChorus.min() < 0.3)
    }

    @Test
    fun `an even song and single drum hits stay as they are`() {
        val even = SofteningSounds.music(30.0) { 0.0 }
        val gains = SofteningSounds.gainsDb(SofteningSounds.play(even, false), SofteningSounds.play(even, true))
        assertTrue("even song ${gains.min()} dB", gains.min() > -0.3)

        val drums = SofteningSounds.drumHits(20.0)
        val drumGains = SofteningSounds.gainsDb(SofteningSounds.play(drums, false), SofteningSounds.play(drums, true))
        val atHit = drumGains[((SofteningSounds.HIT_EVERY_SECONDS * 2 + SofteningSounds.HIT_AFTER_SECONDS) * 10).toInt()]
        assertTrue("drum hit $atHit dB", atHit > -0.5)
    }

    @Test
    fun `nothing gets louder and both channels get the same gain`() {
        val song = SofteningSounds.music(20.0) { if (it.toInt() % 10 < 5) -10.0 else 2.0 }
        for (i in 1 until song.size step 2) song[i] = song[i - 1] * 0.5f
        val without = SofteningSounds.play(song, false)
        val with = SofteningSounds.play(song, true)
        for (i in without.indices) assertTrue(abs(with[i]) <= abs(without[i]))
        for (i in without.indices step 2) assertEquals(with[i] * 0.5f, with[i + 1], 1e-6f)
        assertTrue(SofteningSounds.gainsDb(without, with).min() < -1)
    }

    @Test
    fun `sound that is not loud comes out bit for bit, 16-bit and float`() {
        for (encoding in listOf(C.ENCODING_PCM_16BIT, C.ENCODING_PCM_FLOAT)) {
            val scale = if (encoding == C.ENCODING_PCM_16BIT) 32_768f else 1f
            val quiet = tone(-24.0, 3.0)
            val input = FloatArray(quiet.size) { if (encoding == C.ENCODING_PCM_16BIT) (quiet[it] * scale).toInt().toFloat() else quiet[it] }
            val harness = ProcessorHarness(processor(), encoding = encoding)
            harness.feed(input)
            assertArrayEquals(FloatArray(input.size) { input[it] / scale }, harness.finish(), 0f)
        }
    }

    @Test
    fun `after a loud part and silence the sound is exact again`() {
        val harness = ProcessorHarness(processor())
        val loud = tone(-10.0, 5.0)
        val silence = FloatArray(SofteningSounds.RATE * 2 * 40)
        val quiet = tone(-25.0, 1.0)
        harness.feed(loud + silence + quiet)
        val output = harness.finish()
        assertArrayEquals(quiet, output.copyOfRange(loud.size + silence.size, output.size), 0f)
    }

    @Test
    fun `off, or with levelling off, it does nothing`() {
        val loud = tone(-8.0, 4.0)
        for (sound in listOf(softening.copy(isSofteningOn = false), softening.copy(isLevellingOn = false))) {
            assertFalse(SoundChainSpec.of(sound).isSofteningOn)
            assertFalse(SoundChainSpec.of(sound.copy(isEqOn = false)).isSofteningOn)
            assertArrayEquals(loud, ProcessorHarness(processor(sound)).apply { feed(loud) }.finish(), 0f)
        }
        assertTrue(SoundChainSpec.of(softening.copy(isEqOn = false)).isSofteningOn)
    }

    @Test
    fun `the equalizer and the preamp don't change what counts as loud`() {
        val loud = tone(-10.0, 8.0)
        val plain = ProcessorHarness(processor()).apply { feed(loud) }.finish()
        val boosted = softening.copy(isPreampAuto = false, preampDb = -9.0, points = listOf(EqPoint(100.0, 9.0, 1.0)))
        fun boost(isOn: Boolean) = ProcessorHarness(processor(boosted.copy(isSofteningOn = isOn))).apply { feed(loud) }.finish()
        assertEquals(gainAtEndDb(plain, loud), gainAtEndDb(boost(true), boost(false)), 0.01)
        assertTrue(gainAtEndDb(plain, loud) < -4)
    }

    @Test
    fun `it counts from the song's own loudness, tag, measurement or assumed`() {
        // Tag and measurement: the song is 4 dB over its own average here, whatever levelling adds.
        for (source in listOf(LoudnessSource.TAG, LoudnessSource.MEASURED)) for (lufs in listOf(-26.0, -20.0, -12.0)) {
            val part = tone(lufs + 4, 8.0)
            val song = StreamSong(1L, SongLoudness(lufs, source))
            fun play(isOn: Boolean) = ProcessorHarness(processor(softening.copy(isSofteningOn = isOn), song)).apply { feed(part) }.finish()
            assertEquals(-2.625, gainAtEndDb(play(true), play(false)), 0.1)
        }
        // Not known: a song louder than the assumed −14 LUFS comes closer to the target.
        val unknown = StreamSong(1L, SongLevelling.loudnessOf(null, null))
        val loud = tone(-8.0, 8.0)
        fun play(isOn: Boolean) = ProcessorHarness(processor(softening.copy(isSofteningOn = isOn), unknown)).apply { feed(loud) }.finish()
        assertEquals(-4.125, gainAtEndDb(play(true), play(false)), 0.1)
    }

    @Test
    fun `switched on and off while playing it glides`() {
        val loud = tone(-8.0, 5.0)
        val processor = processor(softening.copy(isSofteningOn = false))
        val harness = ProcessorHarness(processor)
        harness.feed(loud)
        processor.setSpec(SoundChainSpec.of(softening))
        harness.feed(loud)
        processor.setSpec(SoundChainSpec.of(softening.copy(isSofteningOn = false)))
        harness.feed(loud)
        val output = harness.finish()
        assertArrayEquals(loud, output.copyOf(loud.size), 0f)
        assertArrayEquals(loud.copyOfRange(44_100, loud.size), output.copyOfRange(loud.size * 2 + 44_100, output.size), 0f)
        assertTrue(ProcessorHarness.rmsDb(output, 400_000, 440_000) < ProcessorHarness.rmsDb(loud, 100_000, 140_000) - 4)
        // The sine moves at most 0.4 · 2π · 1000 / 44100 = 0.057 per sample; a sudden 6 dB would add up to 0.2.
        var biggestStep = 0f
        for (i in 2 until output.size step 2) biggestStep = maxOf(biggestStep, abs(output[i] - output[i - 2]))
        assertTrue("step $biggestStep", biggestStep < 0.058f)
    }

    /** A stream as the sink starts it: which one, and where in the song. */
    private fun stream(periodUid: Any, atSecond: Double) = StreamMetadata.Builder()
        .setTimeline(Timeline.EMPTY).setPeriodUid(periodUid).setPositionOffsetUs((atSecond * 1e6).toLong()).build()

    /** The gain right after a loud part, when [next] starts next, in dB. */
    private fun gainAfterLoudPart(isSeek: Boolean = false, next: StreamMetadata): Double {
        val processor = processor()
        val harness = ProcessorHarness(processor)
        processor.flush(stream("song", 0.0))
        val loud = tone(-8.0, 6.0)
        harness.feed(loud)
        if (isSeek) processor.onSoundDropped()
        processor.flush(next)
        val more = tone(-8.0, 0.1)
        harness.feed(more)
        val output = harness.finish()
        return ProcessorHarness.rmsDb(output, output.size / 2 - 4_000, output.size / 2) - ProcessorHarness.rmsDb(more, 400, 4_400)
    }

    @Test
    fun `a loud end does not turn down the next song, a repeat or the place after a seek`() {
        assertTrue(gainAfterLoudPart(next = stream("next song", 0.0)) > -0.1)
        assertTrue(gainAfterLoudPart(next = stream("song", 0.0)) > -0.1)
        assertTrue(gainAfterLoudPart(isSeek = true, next = stream("song", 40.0)) > -0.1)
    }

    @Test
    fun `a new speed in the middle of a loud part does not make it jump up`() {
        assertTrue(gainAfterLoudPart(next = stream("song", 6.0)) < -4)
    }

    @Test
    fun `one bad sample does not stop it or silence the song`() {
        for (bad in listOf(Float.NaN, Float.POSITIVE_INFINITY)) {
            val softener = LoudPartSoftener(SofteningSounds.RATE, 1).apply { set(true, SofteningSounds.TARGET_LUFS) }
            val frame = DoubleArray(1)
            val loud = tone(-8.0, 6.0, channelCount = 1)
            var gain = 0.0
            for (i in loud.indices) {
                frame[0] = (if (i == 1000) bad else loud[i]).toDouble()
                gain = softener.next(frame)
                assertTrue(gain > 0 && gain <= 1)
            }
            assertTrue(gain < 0.8)
        }
    }

    @Test
    fun `every sample rate gives the same gain`() {
        val gains = listOf(8_000, 22_050, 44_100, 96_000, 192_000).map { rate ->
            val harness = ProcessorHarness(processor(), sampleRateHz = rate)
            val loud = ProcessorHarness.sine(500.0, 0.4, 6.0, rate)
            harness.feed(loud)
            val output = harness.finish()
            ProcessorHarness.rmsDb(output, output.size / 2 - rate / 10, output.size / 2) -
                ProcessorHarness.rmsDb(loud, loud.size / 2 - rate / 10, loud.size / 2)
        }
        // At 8 kHz the K-weighting, also of the song's own measurement, reads 500 Hz 0.23 dB louder.
        for (gain in gains) assertEquals(gains.last(), gain, 0.2)
        assertTrue(gains.first() < -4)
    }

    /** 8D on: a one-channel file plays on two channels. */
    private class PassingEngine : EffectsEngine {
        override fun start(sampleRateHz: Int, isFresh: Boolean) = Unit
        override fun setTargets(targets: EffectTargets) = Unit
        override fun process(sound: ByteBuffer, frames: Int, channels: Int) = true
        override fun prepare(sampleRateHz: Int, targets: EffectTargets) = true
        override fun release() = Unit
    }

    @Test
    fun `a one-channel file is judged by its one channel, also while 8D plays it on two`() {
        // Its loudness was measured on one channel: at −15 LUFS it is 3 dB over the target.
        val mono = tone(-15.0 + 3.0, 8.0, channelCount = 1)
        fun gain(effects: EffectsStep?): Double {
            val processor = SoundAudioProcessor(SoundChainSpec.of(softening), streamSongOf = { songAtTarget }, effects = effects)
            val harness = ProcessorHarness(processor, channelCount = 1)
            harness.feed(mono)
            val output = harness.finish()
            val channels = output.size / mono.size
            val frames = mono.size
            return ProcessorHarness.rmsDb(output, frames - 4_410, frames, channels) - ProcessorHarness.rmsDb(mono, frames - 4_410, frames, 1)
        }
        val alone = gain(null)
        assertTrue("$alone", alone in -2.0..-1.75)
        assertEquals(alone, gain(EffectsStep(worker, EffectTargets(eightD = 0.5f)) { PassingEngine() }), 0.01)
    }
}
