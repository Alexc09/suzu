package dev.musicplayer.music_player.playback

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.sound.LoudnessSource
import dev.musicplayer.music_player.sound.SongLoudness
import dev.musicplayer.music_player.sound.SongLoudnessTracker
import dev.musicplayer.music_player.sound.SoundAudioProcessor
import dev.musicplayer.music_player.sound.SoundChainSpec
import dev.musicplayer.music_player.sound.SoundLevelTap
import dev.musicplayer.music_player.sound.SoundRenderersFactory
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.TimeUnit
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.sin
import kotlin.random.Random
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/**
 * "Skip silence" on a real player with the app's own sound chain, playing made-up songs of quiet
 * parts and tones. What was heard is measured in the sound that reached the output.
 */
@RunWith(RobolectricTestRunner::class)
class SkipSilencePlaybackTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val outputs = PacedAudioOutputs(context)
    private lateinit var player: ExoPlayer
    private lateinit var skipper: EdgeSilenceSkipper
    private var isOn = true

    /** How many times faster than it plays a song is decoded; null: at once. */
    private var decodeSpeed: Double? = null

    @Before
    fun setUp() {
        val loudness = SongLoudnessTracker({ _, _ -> SongLoudness(-14.0, LoudnessSource.MEASURED) }, { null })
        val renderers = SoundRenderersFactory(context, SoundAudioProcessor(SoundChainSpec.UNCHANGED), loudness, SoundLevelTap()) { sink ->
            PacedDecodingSink(sink.apply { setAudioOutputProvider(outputs) }) { decodeSpeed }
        }
        player = ExoPlayer.Builder(context, renderers).build()
        skipper = EdgeSilenceSkipper(player, Handler(Looper.getMainLooper()), SystemClock::elapsedRealtime) { isOn }
        player.addListener(skipper)
    }

    @After
    fun tearDown() {
        skipper.release()
        player.release()
    }

    /**
     * A part of a song: [seconds] of a tone (or [isNoise]) with peaks this loud (0: digital silence), growing or
     * fading evenly in dB to [endLoudness].
     */
    private class Part(val seconds: Double, val loudness: Float, val endLoudness: Float = loudness, val isNoise: Boolean = false) {
        fun loudnessAt(share: Double) = if (loudness == endLoudness) loudness.toDouble() else loudness * (endLoudness / loudness).toDouble().pow(share)
    }

    private fun quiet(seconds: Double) = Part(seconds, 0f)

    /** The peak level [dbfs] as a share of the loudest there is. */
    private fun db(dbfs: Double) = 10.0.pow(dbfs / 20).toFloat()

    /** A clean recording's own noise. */
    private fun recordedQuiet(seconds: Double) = Part(seconds, db(-66.0), isNoise = true)

    private val note = Part(0.3, A)

    /** [bits] 16: the sound goes through the silence step as 16-bit, 24: as float. */
    private fun play(vararg songs: List<Part>, speed: Float = 1f, secondRate: Int = RATE, bits: Int = 16) {
        val files = songs.mapIndexed { i, parts -> wavFile("$i.wav", parts, if (i == 1) secondRate else RATE, bits) }
        // First: a player that has ended begins with new songs at once, and what it has worked through keeps the old speed.
        player.playbackParameters = PlaybackParameters(speed)
        player.setMediaItems(files.map { MediaItem.fromUri(Uri.fromFile(it)) })
        player.prepare()
        player.play()
    }

    /** Lets the test's clock run until [condition]; returns the seconds that passed on it. */
    private fun runUntil(maxSeconds: Double, condition: () -> Boolean): Double {
        val start = SystemClock.elapsedRealtime()
        while (!condition()) {
            val seconds = (SystemClock.elapsedRealtime() - start) / 1000.0
            check(seconds < maxSeconds) {
                "Still at ${player.currentPosition} ms of song ${player.currentMediaItemIndex} after $seconds s, " +
                    "state ${player.playbackState}, ${player.playerError}"
            }
            // Files are read on another thread, in real time.
            if (player.playbackState == Player.STATE_BUFFERING) Thread.sleep(1)
            shadowOf(Looper.getMainLooper()).idleFor(STEP_MS, TimeUnit.MILLISECONDS)
            shadowOf(player.playbackLooper).idle()
            shadowOf(Looper.getMainLooper()).idle()
        }
        return (SystemClock.elapsedRealtime() - start) / 1000.0
    }

    private val songA = listOf(quiet(8.0), Part(10.0, A), quiet(3.0), Part(15.0, A), quiet(6.0))
    private val songB = listOf(quiet(4.0), Part(20.0, B))

    private fun idle(ms: Long) {
        val end = SystemClock.elapsedRealtime() + ms
        runUntil(ms / 1000.0 + 1) { SystemClock.elapsedRealtime() >= end }
    }

    private fun playToEnd(maxSeconds: Double) = runUntil(maxSeconds) { player.playbackState == Player.STATE_ENDED }

    private fun playTo(ms: Long) = runUntil(120.0) { player.currentPosition >= ms }

    /** What was heard, as runs of quiet (0) and of each tone's loudness, with their seconds. */
    private fun heard(from: Int = 0): List<Pair<Float, Double>> {
        val levels = outputs.heard.drop(from).map { peak ->
            LOUDNESSES.minBy { abs(it - peak) }
        }
        val runs = mutableListOf<Pair<Float, Int>>()
        for (level in levels) {
            val last = runs.lastOrNull()
            if (last?.first == level) runs[runs.lastIndex] = level to last.second + 1 else runs += level to 1
        }
        // Edges between two parts give a block or two of another loudness.
        return runs.filter { it.second > 5 }.map { (level, blocks) -> level to blocks * PacedAudioOutputs.BLOCK_MS / 1000.0 }
    }

    private fun assertHeard(vararg expected: Pair<Float, ClosedFloatingPointRange<Double>>, from: Int = 0) {
        val heard = heard(from)
        assertEquals("$heard", expected.map { it.first }, heard.map { it.first })
        expected.zip(heard).forEach { (wanted, run) -> assertTrue("$run in $heard, not ${wanted.second}", run.second in wanted.second) }
        assertNull(player.playerError)
    }

    /** The seconds of sound sent to the output since [from], quiet parts too. */
    private fun heardSeconds(from: Int) = (outputs.heard.size - from) * PacedAudioOutputs.BLOCK_MS / 1000.0

    private fun secondsOf(song: List<Part>) = song.sumOf { it.seconds }

    /** Plays [song] at every speed, as 16-bit and as float sound: nothing of it is left out, and it has no gaps. */
    private fun assertPlaysInFull(song: List<Part>) {
        for (bits in listOf(16, 24)) for (speed in SPEEDS) {
            val from = outputs.heard.size
            play(song, speed = speed, bits = bits)
            val seconds = playToEnd(400.0)
            val expected = secondsOf(song) / speed
            val name = "$bits bits, speed $speed"
            assertEquals(name, expected, heardSeconds(from), 0.1)
            assertEquals("$name, on the clock", expected, seconds, 0.6)
        }
    }

    /** A tone that is heard in full. */
    private fun all(seconds: Double) = seconds - 0.05..seconds + 0.05

    /** What is left of a skipped quiet part: at most this. */
    private fun atMost(seconds: Double) = 0.0..seconds

    @Test
    fun onlyTheQuietStartAndEndAreSkipped() {
        play(songA)
        playToEnd(60.0)
        assertHeard(0f to atMost(2.1), A to all(10.0), 0f to all(3.0), A to all(15.0), 0f to atMost(1.5))
    }

    @Test
    fun afterAJumpBackTheQuietStartIsSkippedAgain() {
        play(songA)
        playTo(12_000)
        player.seekTo(0)
        val from = outputs.heard.size
        playTo(17_000)
        assertHeard(0f to atMost(2.1), A to 7.0..10.0, from = from)
    }

    @Test
    fun aJumpBackWhilePausedAndFromTheEndSkipItToo() {
        play(songA)
        playTo(12_000)
        player.pause()
        runUntil(5.0) { !player.isPlaying }
        player.seekTo(0)
        idle(5_000)
        var from = outputs.heard.size
        player.play()
        playTo(17_000)
        assertHeard(0f to atMost(2.1), A to 7.0..10.0, from = from)

        playTo(40_000)
        player.seekTo(0)
        from = outputs.heard.size
        runUntil(60.0) { player.currentPosition in 24_000..30_000 }
        assertHeard(0f to atMost(2.1), A to all(10.0), 0f to all(3.0), A to 1.0..10.0, from = from)
    }

    @Test
    fun atAnotherSpeedTheSamePartsAreSkipped() {
        for (speed in listOf(0.5f, 1.5f, 2f)) {
            val from = outputs.heard.size
            play(songA, songB, speed = speed)
            playToEnd(300.0)
            assertHeard(
                0f to atMost(2.1 / speed),
                A to all(10.0 / speed),
                0f to all(3.0 / speed),
                A to all(15.0 / speed),
                // Of the first song's end 1 s, of the second one's start up to 2 s (EdgeSilenceRule.MIN_START_MS).
                0f to atMost(3.1 / speed),
                B to all(20.0 / speed),
                from = from,
            )
        }
    }

    @Test
    fun theNextSongIsHeardInFullAlsoWithAnotherSampleRate() {
        for (rate in listOf(RATE, 2 * RATE)) {
            val from = outputs.heard.size
            play(listOf(Part(20.0, A), quiet(6.0)), songB, listOf(Part(20.0, A)), secondRate = rate)
            playToEnd(200.0)
            assertHeard(A to all(20.0), 0f to atMost(3.1), B to all(20.0), A to all(20.0), from = from)
        }
    }

    @Test
    fun aSilentSongIsSkippedAndTheSongsAroundItAreHeardInFull() {
        for (seconds in listOf(0.5, 5.0, 40.0)) {
            val from = outputs.heard.size
            play(listOf(Part(20.0, A)), listOf(quiet(seconds)), listOf(Part(20.0, B)))
            playToEnd(60.0)
            assertEquals(2, player.currentMediaItemIndex)
            assertHeard(A to all(20.0), 0f to atMost(3.0), B to all(20.0), from = from)
        }
    }

    @Test
    fun aQueueOfOneSilentSongEnds() {
        play(listOf(quiet(60.0)))
        playToEnd(10.0)
        assertNull(player.playerError)
    }

    // The player loads only 50 s ahead. On a phone the 2 s that are left of a long silence are over
    // before the silence is worked through, and nothing is left to hear until the music begins.

    @Test
    fun aQuietStartLongerThanWhatIsLoadedAheadIsSkippedToTheMusic() {
        for ((seconds, decoding, speed) in listOf(Triple(80.0, 20.0, 1f), Triple(120.0, 5.0, 0.5f), Triple(300.0, 100.0, 2f))) {
            decodeSpeed = decoding
            val from = outputs.heard.size
            play(listOf(quiet(seconds), Part(10.0, A)), listOf(quiet(seconds), Part(10.0, B)), speed = speed)
            playToEnd(2 * (seconds / decoding + 13 / speed))
            assertHeard(
                0f to atMost(2.1 / speed),
                A to all(10.0 / speed),
                // Skipping goes on again only after the song has changed: up to half a second later.
                0f to atMost(2.1 / speed + 0.5),
                B to all(10.0 / speed),
                from = from,
            )
        }
    }

    @Test
    fun aLongSilentSongIsSkippedAsFastAsItIsDecoded() {
        decodeSpeed = 20.0
        play(listOf(Part(5.0, A)), listOf(quiet(120.0)), listOf(Part(5.0, B)))
        playToEnd(5 + 6 + 2 + 5 + 2.0)
        assertHeard(A to all(5.0), 0f to atMost(2.6), B to all(5.0))
    }

    @Test
    fun aPauseDuringALongSkipDoesNotStopTheSongFromGoingOn() {
        decodeSpeed = 20.0
        play(listOf(quiet(200.0), Part(10.0, A)))
        idle(5_000)
        player.pause()
        idle(2_000)
        assertTrue("${player.currentPosition}", player.currentPosition < 200_000)
        player.play()
        playToEnd(30.0)
        assertHeard(0f to atMost(2.1), A to all(10.0))
    }

    @Test
    fun theSettingTurnedOffDuringALongSkipPlaysTheRestOfTheSilence() {
        decodeSpeed = 20.0
        play(listOf(quiet(120.0), Part(10.0, A)))
        playTo(30_000)
        // Read before the change: right after it the player gives an older position for about 0.1 s.
        val leftMs = 120_000 - player.currentPosition
        isOn = false
        skipper.update()
        playToEnd(leftMs / 1000.0 + 15)
        assertHeard(0f to leftMs / 1000.0 - 2..leftMs / 1000.0 + 3, A to all(10.0))
    }

    @Test
    fun aRealQuietStartIsSkippedHoweverLongItIs() {
        for (bits in listOf(16, 24)) for (seconds in listOf(8.0, 40.0, 300.0)) for (start in listOf(quiet(seconds), recordedQuiet(seconds))) {
            decodeSpeed = 100.0
            val from = outputs.heard.size
            play(listOf(start, Part(10.0, A)), bits = bits)
            playToEnd(seconds / 100 + 12.5)
            assertHeard(0f to 0.9..1.1, A to all(10.0), from = from)
        }
    }

    @Test
    fun softMusicIsHeardInFull() {
        assertPlaysInFull(listOf(Part(60.0, db(-32.0))))
        assertPlaysInFull(listOf(Part(60.0, db(-50.0))))
    }

    @Test
    fun aSongThatGrowsSlowlyIsHeardFromItsFirstSound() = assertPlaysInFull(listOf(Part(120.0, db(-50.0), db(-20.0)), Part(20.0, 0.5f)))

    @Test
    fun aFadeOutIsHeardDownToSilence() {
        for (bits in listOf(16, 24)) for (speed in SPEEDS) {
            val from = outputs.heard.size
            // It reaches -60 dBFS after 32 s; of the 4 s of silence after that, 1 s stays.
            play(listOf(Part(20.0, 0.5f), Part(12.0, 0.5f, db(-60.0)), Part(4.0, db(-61.0), db(-80.0))), speed = speed, bits = bits)
            playToEnd(100.0)
            assertEquals("$bits bits, speed $speed", (20.0 + 12.0 + 1.0) / speed, heardSeconds(from), 0.4 / speed)
        }
    }

    @Test
    fun restsBetweenNotesStayWholeAtTheStartAndAtTheEnd() {
        for (rest in listOf(0.25, 0.6, 0.9)) {
            val notes = List(20) { listOf(note, quiet(rest)) }.flatten()
            assertPlaysInFull(notes + Part(16.0, B) + notes.dropLast(1))
        }
    }

    @Test
    fun aRestHeldBackMakesNoGapWithASlowDecoder() {
        val song = List(10) { listOf(note, quiet(0.9)) }.flatten() + note
        for ((decoding, speed) in listOf(8.0 to 1f, 16.0 to 2f)) {
            decodeSpeed = decoding
            play(song, speed = speed)
            assertEquals("speed $speed", secondsOf(song) / speed, playToEnd(60.0), 0.6)
        }
    }

    @Test
    fun ofLongRestsAtTheStartOnlyTheFirstOnesAreShortened() {
        for (speed in SPEEDS) {
            val from = outputs.heard.size
            val rests = List(10) { listOf(note, quiet(2.5)) }.flatten()
            play(rests + Part(20.0, B), speed = speed)
            playToEnd(200.0)
            val left = heard(from).filter { it.first == 0f }.map { it.second * speed }
            assertEquals("speed $speed: $left", 10, left.size)
            left.forEach { assertTrue("speed $speed: $left", it > 0.9) }
            left.drop(2).forEach { assertEquals("speed $speed: $left", 2.5, it, 0.1) }
        }
    }

    @Test
    fun aSilenceAfterAClickIsSkippedToo() {
        for (speed in SPEEDS) {
            val from = outputs.heard.size
            play(listOf(Part(0.2, A), quiet(8.0), Part(10.0, B)), speed = speed)
            playToEnd(60.0)
            assertHeard(A to all(0.2 / speed), 0f to atMost(1.1 / speed), B to all(10.0 / speed), from = from)
        }
    }

    /** Mono. */
    private fun wavFile(name: String, parts: List<Part>, rate: Int, bits: Int = 16): File {
        val sampleSize = bits / 8
        val dataSize = parts.sumOf { (it.seconds * rate).toInt() } * sampleSize
        val bytes = ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(rate).putInt(rate * sampleSize).putShort(sampleSize.toShort()).putShort(bits.toShort())
            .put("data".toByteArray()).putInt(dataSize)
        val random = Random(1)
        for (part in parts) {
            val count = (part.seconds * rate).toInt()
            repeat(count) { i ->
                val wave = if (part.isNoise) random.nextDouble(-1.0, 1.0) else sin(2 * PI * 440 * i / rate)
                val sample = part.loudnessAt(i.toDouble() / count) * wave
                if (bits == 16) {
                    bytes.putShort((sample * 32_767).toInt().toShort())
                } else {
                    val steps = (sample * 8_388_607).toInt()
                    bytes.put(steps.toByte()).put((steps shr 8).toByte()).put((steps shr 16).toByte())
                }
            }
        }
        return File(temp.root, name).apply { writeBytes(bytes.array()) }
    }

    private companion object {
        const val RATE = 8_000
        const val STEP_MS = 10L
        const val A = 0.25f
        const val B = 0.6f
        val LOUDNESSES = listOf(0f, A, B)
        val SPEEDS = listOf(0.5f, 1f, 2f)
    }
}
