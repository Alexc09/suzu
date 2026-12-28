package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import java.lang.reflect.Proxy
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.PI
import kotlin.math.sin
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** The levels of what an output plays, with a made-up output, clock and playing position. */
@OptIn(UnstableApi::class)
@RunWith(RobolectricTestRunner::class)
class SoundLevelTapTest {
    private var nowMs = 1_000L
    private val tap = SoundLevelTap { nowMs * 1_000_000 }
    private val watcher: (DoubleArray) -> Unit = {}

    /** Takes at most this many bytes per write, as a full AudioTrack does. */
    private var room = Int.MAX_VALUE
    private var positionMs = 0L

    @After
    fun stop() = tap.unwatch(watcher)

    private fun <T> madeUp(type: Class<T>, answer: (String, Array<Any?>) -> Any?): T = type.cast(
        Proxy.newProxyInstance(type.classLoader, arrayOf(type)) { _, method, args -> answer(method.name, args ?: emptyArray()) },
    )!!

    private val audioTrack = madeUp(AudioOutput::class.java) { name, args ->
        when (name) {
            "write" -> {
                val buffer = args[0] as ByteBuffer
                buffer.position(buffer.position() + minOf(room, buffer.remaining()))
                !buffer.hasRemaining()
            }
            "getPositionUs" -> positionMs * 1000
            else -> null
        }
    }

    private fun open(sampleRateHz: Int = RATE): AudioOutput {
        positionMs = 0
        val provider = madeUp(AudioOutputProvider::class.java) { name, _ -> if (name == "getAudioOutput") audioTrack else null }
        val config = AudioOutputProvider.OutputConfig.Builder()
            .setEncoding(C.ENCODING_PCM_FLOAT).setSampleRate(sampleRateHz).setChannelMask(STEREO_MASK).build()
        return LevelTappingOutputProvider(provider, tap).getAudioOutput(config).also { it.play() }
    }

    private fun AudioOutput.play(sound: FloatArray) {
        val buffer = ByteBuffer.allocateDirect(sound.size * 4).order(ByteOrder.nativeOrder())
        buffer.asFloatBuffer().put(sound)
        while (!write(buffer, 1, 0)) Unit
    }

    /** What is heard [ms] after the output's start. */
    private fun AudioOutput.levelsAt(ms: Long): DoubleArray? {
        nowMs += 5_000
        positionMs = ms - SoundLevelsConfig.DELIVERY_MS
        positionUs
        return tap.levelsNow()
    }

    private fun tone(hz: Double, seconds: Double = 1.0, amplitude: Double = 0.5, rate: Int = RATE) =
        ProcessorHarness.sine(hz, amplitude, seconds, rate)

    private fun middleOf(band: Int) = BandLevels.edgeHz(band + 0.5)

    @Test
    fun `a tone lights its own band and not the others, at every rate`() {
        tap.watch(watcher)
        for (rate in listOf(44_100, 48_000, 96_000, 192_000)) {
            for (band in 0 until 12) {
                val output = open(rate)
                output.play(tone(middleOf(band), rate = rate))
                val levels = output.levelsAt(500)!!
                assertTrue("$rate Hz, band $band: ${levels.toList()}", levels[band] > 0.85)
                for (other in 0 until 12) {
                    // The lowest bands are only a few of the FFT's lines wide, so their neighbours see a little.
                    val most = if (other in band - 1..band + 1 && band < 3) 0.75 else 0.1
                    if (other != band) assertTrue("$rate Hz, tone in $band, band $other: ${levels[other]}", levels[other] < most)
                }
                output.release()
            }
        }
    }

    @Test
    fun `silence gives 0`() {
        tap.watch(watcher)
        val output = open()
        output.play(FloatArray(RATE * 2))
        assertEquals(List(12) { 0.0 }, output.levelsAt(500)!!.toList())
    }

    @Test
    fun `loud and soft music both move the bars, the soft one less`() {
        fun levelsOf(rmsDb: Double): DoubleArray {
            val output = open()
            output.play(pinkNoise(rmsDb))
            return output.levelsAt(500)!!.also { output.release() }
        }
        tap.watch(watcher)
        val loud = levelsOf(-10.0)
        val soft = levelsOf(-30.0)
        for (band in 0 until 12) assertTrue("band $band: ${loud[band]} and ${soft[band]}", loud[band] > soft[band] + 0.2)
        assertTrue("loud ${loud.average()}", loud.average() in 0.6..0.95)
        assertTrue("soft ${soft.average()}", soft.average() in 0.15..0.6)
    }

    @Test
    fun `the player's volume counts, as in a fade`() {
        tap.watch(watcher)
        val output = open()
        output.play(tone(1000.0, amplitude = 0.1))
        val full = output.levelsAt(500)!!.max()
        output.setVolume(0.1f)
        assertEquals(full - 20.0 / (SoundLevelsConfig.FULL_DB - SoundLevelsConfig.EMPTY_DB), output.levelsAt(500)!!.max(), 0.001)
    }

    @Test
    fun `the levels are those of the moment that is heard, not of what was written last`() {
        tap.watch(watcher)
        room = 1000 // Every buffer is taken in pieces.
        val output = open()
        repeat(5) { output.play(tone(middleOf(3), seconds = 0.1) + tone(middleOf(9), seconds = 0.1)) }
        for (ms in 0L until 1000 step 10) {
            val levels = output.levelsAt(ms)!!
            val sinceChange = ms % 100
            if (sinceChange in 25..75) {
                val heard = if (ms / 100 % 2 == 0L) 3 else 9
                assertTrue("at $ms ms: ${levels.toList()}", levels[heard] > levels[12 - heard] + 0.2)
            }
        }
        // Between two answers of the output the clock goes on.
        output.levelsAt(50)
        nowMs += 100
        val later = tap.levelsNow()!!
        assertTrue(later[9] > later[3] + 0.2)
    }

    @Test
    fun `nothing is kept or sent while nobody watches, and a later start is in time`() {
        val output = open()
        output.play(tone(middleOf(3)))
        assertNull(output.levelsAt(500))
        tap.watch(watcher)
        assertNull("written before the start", output.levelsAt(500))
        output.play(tone(middleOf(9)))
        assertNull("this part was not kept", output.levelsAt(900))
        val levels = output.levelsAt(1500)!!
        assertTrue(levels[9] > 0.85 && levels[3] < 0.1)
        tap.unwatch(watcher)
        assertNull(output.levelsAt(1500))
    }

    @Test
    fun `a pause sends nothing, and playing on waits for the output's place`() {
        tap.watch(watcher)
        val output = open()
        output.play(tone(1000.0))
        assertNotNull(output.levelsAt(300))
        output.pause()
        assertNull(output.levelsAt(300))
        output.play()
        assertNull(tap.levelsNow())
        assertNotNull(output.levelsAt(300))
    }

    @Test
    fun `a flush, a seek or a song of another rate leaves nothing old behind`() {
        tap.watch(watcher)
        val output = open()
        output.play(tone(middleOf(3)))
        output.flush()
        output.play()
        positionMs = 0
        output.play(tone(middleOf(9)))
        assertTrue(output.levelsAt(500)!!.let { it[9] > 0.85 && it[3] < 0.1 })

        output.release()
        assertNull(tap.levelsNow())
        val next = open(96_000)
        assertNull("nothing written yet", next.levelsAt(500))
        next.play(tone(middleOf(6), rate = 96_000))
        assertTrue(next.levelsAt(500)!!.let { it[6] > 0.85 && it[9] < 0.1 })
    }

    @Test
    fun `after the last sound the bars are empty`() {
        tap.watch(watcher)
        val output = open()
        output.play(tone(1000.0))
        assertEquals(0.0, output.levelsAt(1100)!!.max(), 0.0)
    }

    @Test
    fun `the watcher is called again and again, until it stops`() {
        val calls = CountDownLatch(3)
        val counting: (DoubleArray) -> Unit = { calls.countDown() }
        val output = open()
        tap.watch(counting)
        output.play(tone(1000.0))
        output.levelsAt(500)
        assertTrue(calls.await(5, TimeUnit.SECONDS))
        tap.unwatch(counting)
        assertNull(tap.levelsNow())
    }

    /** As much sound in every octave, like music: many tones, evenly spread to the ear. */
    private fun pinkNoise(rmsDb: Double): FloatArray {
        val tones = 120
        val amplitude = SoundAudioProcessor.decibelsToGain(rmsDb) * kotlin.math.sqrt(2.0 / tones)
        val mono = DoubleArray(RATE)
        for (tone in 0 until tones) {
            val hz = BandLevels.edgeHz(12 * (tone + 0.5) / tones)
            for (i in mono.indices) mono[i] += amplitude * sin(2 * PI * hz * i / RATE + tone * tone)
        }
        return FloatArray(RATE * 2) { mono[it / 2].toFloat() }
    }

    private companion object {
        const val RATE = 48_000
        const val STEREO_MASK = 12
    }
}
