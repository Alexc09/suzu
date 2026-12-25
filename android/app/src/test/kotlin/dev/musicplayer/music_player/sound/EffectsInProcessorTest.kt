package dev.musicplayer.music_player.sound

import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** How [SoundAudioProcessor] uses the effects, with a made-up effect; the real ones have an on-device test. */
class EffectsInProcessorTest {
    /** Halves the sound while something is on. */
    private class HalvingEngine : EffectsEngine {
        val starts = ArrayList<Pair<Int, Boolean>>()
        val targets = ArrayList<EffectTargets>()
        var processCalls = 0

        override fun start(sampleRateHz: Int, isFresh: Boolean) {
            starts.add(sampleRateHz to isFresh)
        }

        override fun setTargets(targets: EffectTargets) {
            this.targets.add(targets)
        }

        override fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean {
            processCalls++
            // As the real one, which takes 8 to 384 kHz.
            if (starts.last().first !in 8_000..384_000 || !targets.last().isAnyOn) return false
            for (i in 0 until frames * channels) sound.putFloat(i * 4, sound.getFloat(i * 4) / 2)
            return true
        }

        override fun prepare(sampleRateHz: Int, targets: EffectTargets) = true

        override fun release() = Unit
    }

    private val worker = Executors.newSingleThreadScheduledExecutor()
    private val engine = HalvingEngine()
    private val hall = EffectTargets(reverb = 0.5f)
    private val monoNews = ArrayList<Boolean>()

    @After
    fun stopWorker() {
        worker.shutdownNow()
    }

    private fun processor(targets: EffectTargets, song: StreamSong? = null) = SoundAudioProcessor(
        SoundChainSpec.UNCHANGED,
        streamSongOf = { song },
        effects = EffectsStep(worker, targets) { engine },
        onMonoChanged = { monoNews.add(it) },
    )

    private fun waitForWorker() {
        worker.submit {}.get(5, TimeUnit.SECONDS)
    }

    private val tone = ProcessorHarness.sine(440.0, 0.5, 0.2)

    @Test
    fun `effects change the sound in blocks of any size and are left out once they are off`() {
        val processor = processor(hall)
        val harness = ProcessorHarness(processor)
        harness.feed(tone, framesPerBlock = 3001)
        processor.setEffects(EffectTargets.OFF)
        waitForWorker()
        harness.feed(tone, framesPerBlock = 777)
        harness.feed(tone)
        assertArrayEquals(FloatArray(tone.size) { tone[it] / 2 } + tone + tone, harness.finish(), 0f)
        val callsWhileOn = 9 // 8820 frames in buffers of 3001, 3001 and 2818: three calls each
        assertEquals(callsWhileOn + 1, engine.processCalls)
    }

    @Test
    fun `switched on in the middle of a song, the engine learns the rate first`() {
        val processor = processor(EffectTargets.OFF)
        val harness = ProcessorHarness(processor)
        harness.feed(tone)
        assertTrue(engine.starts.isEmpty())
        processor.setEffects(hall)
        waitForWorker()
        harness.feed(tone)
        assertEquals(listOf(44_100 to false), engine.starts)
        assertArrayEquals(tone + FloatArray(tone.size) { tone[it] / 2 }, harness.finish(), 0f)
    }

    @Test
    fun `only dropped sound makes a fresh start, the next song goes on`() {
        val processor = processor(hall)
        ProcessorHarness(processor)
        processor.flush()
        processor.onSoundDropped()
        processor.flush()
        processor.flush()
        assertEquals(listOf(false, false, true, false), engine.starts.map { it.second })
    }

    @Test
    fun `the beat follows the song's tempo and the speed`() {
        val processor = processor(hall, StreamSong(1L, SongLevelling.loudnessOf(null, null), bpm = 100.0))
        processor.setSpeed(0.8f)
        ProcessorHarness(processor)
        assertEquals(0.75f, engine.targets.last().beatSeconds, 1e-6f)
    }

    @Test
    fun `a song without a tempo gets the usual beat`() {
        ProcessorHarness(processor(hall))
        assertEquals(0.5f, engine.targets.last().beatSeconds, 0f)
    }

    private val badNumbers =
        listOf(Double.NaN, Double.POSITIVE_INFINITY, Double.NEGATIVE_INFINITY, 0.0, 1e-40, 1e-6, -120.0, 19.0, 401.0, 1e30)

    @Test
    fun `a tempo that can't be one gives the usual beat, and so does a speed that can't be one`() {
        for (bpm in badNumbers) {
            ProcessorHarness(processor(hall, StreamSong(1L, SongLevelling.loudnessOf(null, null), bpm)))
            assertEquals("$bpm BPM", 0.5f, engine.targets.last().beatSeconds, 0f)
        }
        for (speed in listOf(Float.NaN, Float.POSITIVE_INFINITY, 0f, -1f)) {
            val processor = processor(hall)
            processor.setSpeed(speed)
            ProcessorHarness(processor)
            assertEquals("speed $speed", 0.5f, engine.targets.last().beatSeconds, 0f)
        }
    }

    @Test
    fun `amounts out of range are clamped before they reach the engine`() {
        val tooMuch = SoundEffects(true, 900, ReverbRoom.HALL, -5, 101, Long.MAX_VALUE, Long.MIN_VALUE, -900, 50, 250, -1, 100, 30, emptyMap())
        val targets = EffectTargets.of(tooMuch)
        assertEquals(
            EffectTargets(
                0f, -1f, 0.5f, 1f, 1f, 0f, 1f, ReverbRoom.HALL,
                // The Filter tile at 100 % (clamped): low-pass at 200 Hz (TileMeanings).
                settings = EngineSettings.of(TileMeanings.engineSettings(emptyMap(), 100)),
                compressor = 1f, eightD = 0f, filter = 1f, phaser = 0.3f,
            ),
            targets,
        )
    }

    @Test
    fun `each setting reaches the engine in the place of its C++ Setting, the others standard`() {
        val effects = SoundEffects(true, 50, ReverbRoom.HALL, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, mapOf("reverbDecay" to 6.0, "widthMonoBass" to 80.0, "nonsense" to 1.0))
        val values = EffectTargets.of(effects).settings.values
        assertEquals(38, values.size)
        assertEquals(6f, values[0], 0f)    // kReverbDecay
        assertEquals(80f, values[20], 0f)  // kWidthMonoBass
        // The filter's cutoff and Q always come from its tile (TileMeanings).
        assertEquals(34, values.count { it.isNaN() })
        assertEquals(20_000f, values[31], 0.01f)  // kFilterCutoff: the Filter tile at 0
        assertEquals(
            EngineSettings.of(TileMeanings.engineSettings(emptyMap(), 0)),
            EffectTargets.of(effects.copy(settings = emptyMap())).settings,
        )
        // The C++ order (effect_settings.h): a new name only ever goes at the end.
        assertEquals(
            listOf(
                "reverbDecay", "reverbPreDelay", "reverbHighCut", "reverbSize", "delayTime", "delayFeedback", "delayPingPong",
                "delayTone", "chorusRate", "chorusDepth", "flangerRate", "flangerDepth", "flangerFeedback", "lofiCutoff",
                "lofiWowFlutter", "lofiDrive", "lofiCrackle", "lofiHiss", "vocalsBand", "vocalsCut", "widthMonoBass",
                "compressorThreshold", "compressorRatio", "compressorAttack", "compressorRelease", "compressorDetector",
                "eightDRate", "eightDSync", "eightDBeats", "eightDDepth", "filterType", "filterCutoff", "filterResonance",
                "phaserRate", "phaserDepth", "phaserFeedback", "phaserStages", "phaserSpread",
            ),
            EngineSetting.entries.map { it.key },
        )
    }

    @Test
    fun `each effect alone counts as on`() {
        val fields = EffectTargets::class.java.declaredFields.filter { !java.lang.reflect.Modifier.isStatic(it.modifiers) }
        val constructor = EffectTargets::class.java.declaredConstructors.single { it.parameterCount == fields.size }
        fun targetsWith(changed: String, value: Float): EffectTargets {
            val values = fields.map { field ->
                field.isAccessible = true
                if (field.name == changed) value else field.get(EffectTargets.OFF)
            }
            return constructor.newInstance(*values.toTypedArray()) as EffectTargets
        }
        // Every number in EffectTargets is an effect's amount, but for these two.
        val aboutTheSong = setOf("beatSeconds", "level")
        val amounts = fields.filter { it.type == Float::class.java }.map { it.name } - aboutTheSong
        assertTrue(amounts.isNotEmpty())
        assertFalse(EffectTargets.OFF.isAnyOn)
        for (name in amounts) assertTrue(name, targetsWith(name, 0.5f).isAnyOn)
        for (name in aboutTheSong) assertFalse(name, targetsWith(name, 0.9f).isAnyOn)
        assertTrue("mono", EffectTargets(width = -1f).isAnyOn)
    }

    @Test
    fun `5_1 plays without effects`() {
        val sixChannels = ProcessorHarness.sine(440.0, 0.5, 0.1, channelCount = 6)
        val harness = ProcessorHarness(processor(hall), channelCount = 6)
        harness.feed(sixChannels)
        assertArrayEquals(sixChannels, harness.finish(), 0f)
        assertEquals(0, engine.processCalls)
    }

    @Test
    fun `the effects are on again in a two-channel song after a 5_1 one`() {
        val song = SongForEffects(beatSeconds = 0.5f, level = 1f, isMono = false)
        val step = EffectsStep(worker, hall) { engine }
        val isActiveAfterStart = listOf(2, 6, 2).map { channels ->
            step.start(44_100, channels, isFresh = false, song)
            step.isActive
        }
        assertEquals(listOf(true, false, true), isActiveAfterStart)
    }

    @Test
    fun `one channel is mono, and its width stays the original`() {
        ProcessorHarness(processor(hall.copy(width = 1f)), channelCount = 1)
        assertEquals(listOf(true), monoNews)
        assertEquals(0f, engine.targets.last().width, 0f)
    }

    @Test
    fun `two equal channels are found to be mono, and a difference makes them stereo again`() {
        val harness = ProcessorHarness(processor(hall.copy(width = 1f)))
        harness.feed(ProcessorHarness.sine(440.0, 0.5, 2.5))
        assertFalse(monoNews.last())
        harness.feed(ProcessorHarness.sine(440.0, 0.5, 1.5))
        assertTrue(monoNews.last())
        assertEquals(0f, engine.targets.last().width, 0f)
        val stereo = ProcessorHarness.sine(440.0, 0.5, 0.6).also { for (i in it.indices step 2) it[i] = 0f }
        harness.feed(stereo)
        assertEquals(listOf(false, true, false), monoNews)
        assertEquals(1f, engine.targets.last().width, 0f)
    }

    private val monoTone = ProcessorHarness.sine(440.0, 0.5, 0.1, channelCount = 1)

    /** Each one-channel sample on both channels, as [scale] of it. */
    private fun onBothChannels(samples: FloatArray, scale: Float = 1f) = FloatArray(samples.size * 2) { samples[it / 2] * scale }

    @Test
    fun `a one-channel file stays one channel, bit for bit, while 8D is off`() {
        val processor = processor(hall)
        val harness = ProcessorHarness(processor, channelCount = 1)
        harness.feed(monoTone)
        assertFalse(processor.takeStereoSwitch())
        processor.setEffects(EffectTargets.OFF)
        waitForWorker()
        harness.feed(monoTone)
        assertArrayEquals(FloatArray(monoTone.size) { monoTone[it] / 2 } + monoTone, harness.finish(), 0f)
    }

    @Test
    fun `a one-channel file goes out on two channels when 8D is on from the start`() {
        val processor = processor(EffectTargets(eightD = 1f))
        val harness = ProcessorHarness(processor, channelCount = 1)
        assertFalse(processor.takeStereoSwitch())
        harness.feed(monoTone)
        assertArrayEquals(onBothChannels(monoTone, 0.5f), harness.finish(), 0f)
    }

    @Test
    fun `8D switched on during a one-channel file asks the sink once to configure again, then plays on two channels`() {
        val processor = processor(hall)
        val harness = ProcessorHarness(processor, channelCount = 1)
        harness.feed(monoTone)
        processor.setEffects(EffectTargets(eightD = 1f))
        waitForWorker()
        assertTrue(processor.takeStereoSwitch())
        assertFalse("only once", processor.takeStereoSwitch())
        // What the sink's drain, configure and flush do.
        harness.finish()
        assertEquals(2, processor.configure(AudioFormat(44_100, 1, C.ENCODING_PCM_FLOAT)).channelCount)
        processor.flush()
        assertFalse(processor.takeStereoSwitch())
        harness.feed(monoTone)
        assertArrayEquals(FloatArray(monoTone.size) { monoTone[it] / 2 } + onBothChannels(monoTone, 0.5f), harness.finish(), 0f)
    }

    @Test
    fun `after a song at a rate the effects can't take, the next one has them again`() {
        for (rate in listOf(6_000, 768_000)) {
            for (isPicked in listOf(false, true)) {
                val processor = processor(hall)
                val halved = listOf(44_100, rate, 44_100).map {
                    if (isPicked) processor.onSoundDropped()
                    val harness = ProcessorHarness(processor, sampleRateHz = it)
                    harness.feed(tone)
                    harness.finish()[101] == tone[101] / 2
                }
                assertEquals("$rate Hz, picked $isPicked", listOf(true, false, true), halved)
            }
        }
    }

    @Test
    fun `a two-channel file never asks for a switch`() {
        val processor = processor(EffectTargets(eightD = 1f))
        ProcessorHarness(processor).feed(tone)
        assertFalse(processor.takeStereoSwitch())
    }
}
