package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.analysis.chords.BeatProgress
import dev.musicplayer.music_player.analysis.chords.EssentiaBeatFinder
import dev.musicplayer.music_player.analysis.chords.SongBeats
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/** The order of the calls to libtempokey.so and that each native sound is freed exactly once, on every way out. */
@RunWith(RobolectricTestRunner::class)
class EssentiaSoundTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")
    private val noModels = lazy<EssentiaModels> { throw AssertionError("EffNet must not load for BPM and key") }
    private val native = FakeSoundCalls()
    private val beatFinder = EssentiaBeatFinder { native }

    /** What the real library must never see (it would end the app) fails the test, on whatever thread it happened. */
    @After
    fun noCallBrokeTheRulesAndNothingIsLeft() {
        assertEquals(emptyList<String>(), native.brokenRules)
        assertEquals("sounds that nobody freed", emptySet<Long>(), native.alive())
    }

    private fun analyse(decoder: AudioDecoder, isOnOtherThread: Boolean = false): AnalysedSong {
        val executor = if (isOnOtherThread) Executors.newSingleThreadExecutor() else null
        try {
            return SongAnalyser(decoder, noModels, tempoKeyDetector = EssentiaTempoKeyDetector { native }, tempoKeyExecutor = executor)
                .analyse(uri, setOf(SongPart.TEMPO_KEY))
        } finally {
            executor?.shutdown()
        }
    }

    @Test
    fun aSongIsOpenedPushedDetectedAndFreed() {
        for (isOnOtherThread in listOf(false, true)) {
            native.calls.clear()
            val song = analyse(SineDecoder(context, seconds = 10, rate = RATE), isOnOtherThread)
            assertEquals(listOf("open", "push", "detect", "free"), native.steps())
            assertEquals(native.answer, song.extras.tempoKey)
        }
        assertEquals(10 * RATE, native.lastSound.size)
    }

    @Test
    fun theSoundIsFreedBeforeTheLanguageIsDetected() {
        var stepsBefore = emptyList<String>()
        val language = object : LanguageDetector {
            override val version = 1
            override fun detect(clip16k: FloatArray): LanguageGuess {
                stepsBefore = native.steps()
                return LanguageGuess("ja", 0.9)
            }
            override fun close() {}
        }
        SongAnalyser(SineDecoder(context, seconds = 40, rate = 8_000), noModels, language, EssentiaTempoKeyDetector { native })
            .analyse(uri, setOf(SongPart.TEMPO_KEY, SongPart.LANGUAGE))
        assertEquals(listOf("open", "push", "detect", "free"), stepsBefore)
    }

    @Test
    fun aSongOfUnknownLengthPastTheWindowFreesItsFirstSoundBeforeTheSecondDecode() {
        val decoder = SineDecoder(context, seconds = 700, rate = RATE, declaresLength = false)
        val song = analyse(decoder)
        assertEquals(2, decoder.decodeCount)
        assertEquals(listOf("open", "push", "free", "open", "push", "detect", "free"), native.steps())
        assertEquals(600 * RATE, native.lastSound.size)
        assertEquals(native.answer, song.extras.tempoKey)
    }

    @Test
    fun aSongFarShorterThanItDeclaresFreesItsFirstSoundBeforeTheSecondDecode() {
        // Declared so long that it ends before its middle 10 minutes do.
        val song = analyse(Frames(400L * RATE, declared = 1000L * RATE))
        assertEquals(listOf("open", "push", "free", "open", "push", "detect", "free"), native.steps())
        assertEquals(400 * RATE, native.lastSound.size)
        assertEquals(native.answer, song.extras.tempoKey)
    }

    @Test
    fun aDetectorThatFailsToOpenCostsOnlyBpmAndKey() {
        val broken = object : TempoKeyDetector {
            override val version = 1
            override fun openSound(sampleRate: Int, expectedFrames: Long): TempoKeySound = throw IllegalStateException("broken")
        }
        val decoder = SineDecoder(context, seconds = 10, rate = 8_000)
        val song = SongAnalyser(decoder, noModels, tempoKeyDetector = broken).analyse(uri, setOf(SongPart.TEMPO_KEY, SongPart.LOUDNESS))
        assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
        assertEquals(1, decoder.decodeCount)
    }

    @Test
    fun anEmptySongAsksTheLibraryForNothing() {
        val song = analyse(Frames(0))
        assertEquals(listOf("open", "free"), native.steps())
        assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
    }

    @Test
    fun aSongOfOneSampleIsDetected() {
        analyse(Frames(1))
        assertEquals(listOf("open", "push", "detect", "free"), native.steps())
        assertEquals(1, native.lastSound.size)
    }

    @Test
    fun aFailedDetectCostsOnlyBpmAndKey() {
        native.answer = null
        val song = analyse(SineDecoder(context, seconds = 10, rate = RATE), isOnOtherThread = true)
        assertEquals(listOf("open", "push", "detect", "free"), native.steps())
        assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
    }

    @Test
    fun noMemoryCostsOnlyBpmAndKeyAndNoSecondDecode() {
        for ((opens, pushes, steps) in listOf(
            Triple(0, 0, listOf("open")),
            Triple(1, 3, listOf("open", "push", "free")),
        )) {
            native.calls.clear()
            native.opensThatFit = opens
            native.pushesThatFit = pushes
            // At a rate where the sine can be heard, so that the song has a loudness.
            val decoder = SineDecoder(context, seconds = 700, rate = 8_000, declaresLength = false)
            val song = SongAnalyser(decoder, noModels, tempoKeyDetector = EssentiaTempoKeyDetector { native })
                .analyse(uri, setOf(SongPart.TEMPO_KEY, SongPart.LOUDNESS))
            assertEquals(steps, native.steps())
            assertEquals(1, decoder.decodeCount)
            assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
            assertTrue(song.failedParts.getValue(SongPart.TEMPO_KEY).startsWith("OutOfMemoryError"))
            assertEquals(R128Loudness.VERSION, song.extras.loudnessVersion)
        }
    }

    @Test
    fun aDecoderThatStopsHalfwayFreesTheSound() {
        assertThrows(AudioDecodeException::class.java) { analyse(Frames(5000, failsAtEnd = true)) }
        assertEquals(listOf("open", "push", "free"), native.steps())
    }

    @Test
    fun aSecondDecodeThatStopsHalfwayFreesItsSoundToo() {
        val decoder = Frames(3L * RATE * TempoKeyDetector.MAX_SECONDS / 2, declared = null, failsAtDecode = 2)
        assertThrows(AudioDecodeException::class.java) { analyse(decoder) }
        assertEquals(listOf("open", "push", "free", "open", "push", "free"), native.steps())
    }

    @Test
    fun aRunThatTheExecutorRefusesFreesTheSound() {
        val closed = Executors.newSingleThreadExecutor().also { it.shutdown() }
        val analyser = SongAnalyser(Frames(100), noModels, tempoKeyDetector = EssentiaTempoKeyDetector { native }, tempoKeyExecutor = closed)
        assertThrows(Exception::class.java) { analyser.analyse(uri, setOf(SongPart.TEMPO_KEY)) }
        assertEquals(listOf("open", "push", "free"), native.steps())
    }

    @Test
    fun closingWaitsForACallOnAnotherThread() {
        for ((name, call) in listOf<Pair<String, (EssentiaSound) -> Unit>>(
            "push" to { it.push(FloatArray(10), 0, 10) },
            "detect" to { it.detect() },
            "beats" to { it.beats { true } },
        )) {
            val sound = EssentiaSound(native, RATE, 10)
            sound.push(FloatArray(10), 0, 10)
            val started = CountDownLatch(1)
            val goOn = CountDownLatch(1)
            native.duringCall = {
                started.countDown()
                goOn.await(WAIT_SECONDS, TimeUnit.SECONDS)
            }
            val calling = thread { call(sound) }
            assertTrue(started.await(WAIT_SECONDS, TimeUnit.SECONDS))
            val closing = thread { sound.close() }
            while (closing.state != Thread.State.BLOCKED && closing.isAlive) Thread.sleep(1)
            assertEquals("not freed during $name", 1, native.alive().size)
            goOn.countDown()
            calling.join()
            closing.join()
            assertEquals(name, emptySet<Long>(), native.alive())
            native.duringCall = {}
        }
    }

    @Test
    fun aClosedSoundNeverReachesTheLibraryAgain() {
        val sound = EssentiaSound(native, RATE, 10)
        sound.close()
        sound.close()
        assertThrows(IllegalStateException::class.java) { sound.push(FloatArray(1), 0, 1) }
        assertThrows(IllegalStateException::class.java) { sound.detect() }
        assertThrows(IllegalStateException::class.java) { sound.beats { true } }
        assertEquals(listOf("open", "free"), native.steps())
    }

    @Test
    fun aRangeOutsideTheArrayNeverReachesTheLibrary() {
        EssentiaSound(native, RATE, 10).use { sound ->
            for ((from, count) in listOf(0 to 5, 3 to 2, -1 to 2, 0 to -1, 1 to Int.MAX_VALUE)) {
                assertThrows(IllegalArgumentException::class.java) { sound.push(FloatArray(4), from, count) }
            }
        }
        assertEquals(listOf("open", "free"), native.steps())
    }

    @Test
    fun aPhoneWithoutTheLibraryHasNoAnswersAndNoErrors() {
        val sound = EssentiaTempoKeyDetector { null }.openSound(RATE, 10)
        sound.push(FloatArray(10), 0, 10)
        assertNull(sound.detect())
        val beats = SongBeats(EssentiaBeatFinder { null }, RATE, 10) { true }
        beats.push(FloatArray(10), 10)
        assertEquals(0, beats.finish().beats.size)
    }

    /** What each piece of a long song got from an older version, which kept the whole piece in one array. */
    private fun oldPieces(song: FloatArray, piece: Int, overlap: Int): List<FloatArray> {
        val pieces = ArrayList<FloatArray>()
        var start = 0
        while (true) {
            pieces.add(song.copyOfRange(start, minOf(start + piece, song.size)))
            if (start + piece >= song.size) return pieces
            start += piece - overlap
        }
    }

    @Test
    fun thePiecesOfALongSongHaveTheSameSamplesForAnyBlockSize() {
        val piece = 60 * RATE
        // Ends inside a piece, exactly with one, and one sample after one.
        for (frames in listOf(200 * RATE + 7, piece + 2 * (piece - 10 * RATE), piece + 1)) {
            val song = FloatArray(frames) { it.toFloat() }
            for (block in listOf(1, 333, 4096, 2 * piece + 5)) {
                native.sounds.clear()
                val beats = SongBeats(beatFinder, RATE, null, pieceSeconds = 60) { true }
                for (at in 0 until frames step block) {
                    val count = minOf(block, frames - at)
                    beats.push(song.copyOfRange(at, at + count), count)
                }
                beats.finish()
                val expected = oldPieces(song, piece, 10 * RATE)
                assertEquals("$frames in blocks of $block", expected.size, native.sounds.size)
                expected.zip(native.sounds).forEach { (old, new) -> assertArrayEquals(old, new.toFloatArray(), 0f) }
            }
        }
    }

    @Test
    fun aSongFarLongerThanItDeclaresGoesOnInPiecesOfItsRoom() {
        for (declared in listOf(0, 1, 5 * RATE)) for (frames in listOf(0, 1, declared + 60 * RATE, declared + 60 * RATE + 1, 700 * RATE)) {
            native.sounds.clear()
            val song = FloatArray(frames) { it.toFloat() }
            SongBeats(beatFinder, RATE, declared.toLong()) { true }.use { beats ->
                for (at in 0 until frames step 4096) {
                    val count = minOf(4096, frames - at)
                    beats.push(song.copyOfRange(at, at + count), count)
                }
                beats.finish()
            }
            val expected = oldPieces(song, declared + 60 * RATE, 10 * RATE)
            assertEquals("$frames declared as $declared", expected.size, native.sounds.size)
            expected.zip(native.sounds).forEach { (old, new) -> assertArrayEquals(old, new.toFloatArray(), 0f) }
        }
    }

    @Test
    fun onlyOnePieceOfALongSongIsHeldAtATime() {
        val beats = SongBeats(beatFinder, RATE, null, pieceSeconds = 60) { true }
        beats.push(FloatArray(RATE * 115), RATE * 115)
        beats.finish()
        beats.close()
        assertEquals(listOf("open", "push", "beats", "free", "open", "push", "beats", "free", "open", "push", "beats", "free"), native.steps())
    }

    @Test
    fun aStoppedSongFreesItsSound() {
        // Stopped while the sound still comes, and while the beats are looked for.
        val halfway = SongBeats(beatFinder, RATE, null) { true }
        halfway.push(FloatArray(10), 10)
        halfway.close()
        halfway.close()
        assertThrows(IllegalStateException::class.java) { halfway.push(FloatArray(1), 1) }
        assertEquals(listOf("open", "push", "free"), native.steps())

        native.calls.clear()
        val whileFinding = SongBeats(beatFinder, RATE, null) { false }
        whileFinding.push(FloatArray(10), 10)
        assertEquals(0, whileFinding.finish().beats.size)
        assertEquals(listOf("open", "push", "beats", "free"), native.steps())
    }

    @Test
    fun aBeatListenerThatThrowsFreesTheSound() {
        val beats = SongBeats(beatFinder, RATE, null) { error("stopped") }
        beats.push(FloatArray(10), 10)
        assertThrows(IllegalStateException::class.java) { beats.finish() }
        assertEquals(listOf("open", "push", "beats", "free"), native.steps())
    }

    @Test
    fun aBlockThatDoesNotFitFreesTheBeatsSound() {
        native.pushesThatFit = 1
        val beats = SongBeats(beatFinder, RATE, null) { true }
        beats.push(FloatArray(10), 10)
        assertThrows(OutOfMemoryError::class.java) { beats.push(FloatArray(10), 10) }
        assertEquals("freed at once", emptySet<Long>(), native.alive())
        beats.close()
        assertEquals(listOf("open", "push", "free"), native.steps())
    }

    /** Sends [frames] samples; declares them, or [declared]. */
    private inner class Frames(
        private val frames: Long,
        private val declared: Long? = frames,
        private val failsAtEnd: Boolean = false,
        private val failsAtDecode: Int = 1,
    ) : AudioDecoder(context, mp3 = null) {
        private var decodes = 0

        override fun decode(
            uri: Uri,
            onFormat: (DecodedFormat) -> Unit,
            onMono: (FloatArray, Int) -> Unit,
            onInterleaved: InterleavedChunk?,
        ): Int {
            decodes++
            onFormat(DecodedFormat(RATE, declared))
            var left = frames
            while (left > 0) {
                val count = minOf(left, 4096L).toInt()
                onMono(FloatArray(count) { 0.5f }, count)
                left -= count
            }
            if ((failsAtEnd || failsAtDecode > 1) && decodes == failsAtDecode) throw AudioDecodeException("The file ends here")
            return RATE
        }
    }

    /** Stands in for libtempokey.so and notes each broken rule of [SoundCalls]. */
    private class FakeSoundCalls : SoundCalls {
        val calls = ArrayList<String>()
        val brokenRules = ArrayList<String>()
        var answer: TempoKey? = TempoKey(120.0, 3.0, "C major", 0.8)
        var opensThatFit = Int.MAX_VALUE
        var pushesThatFit = Int.MAX_VALUE
        var duringCall: () -> Unit = {}

        /** The samples of each sound, in the order they were opened. */
        val sounds = ArrayList<ArrayList<Float>>()
        val lastSound get() = sounds.last()
        private val open = HashMap<Long, ArrayList<Float>>()
        private val ended = HashSet<Long>()
        private var last = 0L

        /** The calls, with several pushes after each other as one. */
        @Synchronized
        fun steps() = calls.filterIndexed { i, call -> call != "push" || calls.getOrNull(i - 1) != "push" }

        @Synchronized
        fun alive(): Set<Long> = open.keys.toSet()

        @Synchronized
        private fun note(call: String, sound: Long) {
            calls.add(call)
            if (sound !in open) brokenRules.add("$call of a sound that is not open")
        }

        @Synchronized
        override fun open(sampleRate: Int, expectedSamples: Long): Long {
            calls.add("open")
            if (opensThatFit-- <= 0) return 0
            if (open.isNotEmpty()) brokenRules.add("two sounds at once")
            last++
            open[last] = ArrayList<Float>().also { sounds.add(it) }
            return last
        }

        override fun push(sound: Long, samples: FloatArray, from: Int, count: Int): Boolean {
            duringCall()
            return add(sound, samples, from, count)
        }

        @Synchronized
        private fun add(sound: Long, samples: FloatArray, from: Int, count: Int): Boolean {
            note("push", sound)
            if (sound in ended) brokenRules.add("push after detect or beats")
            if (pushesThatFit-- <= 0) return false
            for (i in from until from + count) open[sound]?.add(samples[i])
            return true
        }

        override fun detect(sound: Long, out: DoubleArray): String? {
            note("detect", sound)
            ended.add(sound)
            duringCall()
            val found = answer ?: return null
            out[0] = found.bpm
            out[1] = found.bpmConfidence
            out[2] = found.keyStrength
            return found.key
        }

        override fun beats(sound: Long, progress: BeatProgress, key: Array<String?>): FloatArray? {
            note("beats", sound)
            ended.add(sound)
            duringCall()
            if (!progress.onProgress(1f)) return null
            key[0] = "A minor"
            return FloatArray(0)
        }

        @Synchronized
        override fun free(sound: Long) {
            note("free", sound)
            open.remove(sound)
        }
    }

    private companion object {
        /** Low, so that 700 seconds are few samples. */
        const val RATE = 100
        const val WAIT_SECONDS = 10L
    }
}
