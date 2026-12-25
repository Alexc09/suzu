package dev.musicplayer.music_player.playback

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.TimeUnit

/** A real player on a silent, made-up WAV file. */
@RunWith(RobolectricTestRunner::class)
class FreshAudioOutputTest {
    @get:Rule
    val temp = TemporaryFolder()

    private lateinit var outputs: PacedAudioOutputs
    private lateinit var player: ExoPlayer
    private lateinit var watched: StandstillPlayer
    private lateinit var output: FreshAudioOutput
    private var nowMs = 0L
    private val states = mutableListOf<Int>()

    /** Counts the stops, keeps the places it was prepared at, and can report a position that stands still. */
    private class StandstillPlayer(player: Player) : ForwardingPlayer(player) {
        var stoodAtMs: Long? = null
        var stops = 0
        val preparedAtMs = mutableListOf<Long>()

        override fun getCurrentPosition(): Long = stoodAtMs ?: super.getCurrentPosition()

        override fun stop() {
            stops++
            super.stop()
        }

        override fun prepare() {
            preparedAtMs.add(currentPosition)
            super.prepare()
        }
    }

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        outputs = PacedAudioOutputs(context)
        player = pacedPlayer(context, outputs)
        watched = StandstillPlayer(player)
        output = FreshAudioOutput(watched, Handler(Looper.getMainLooper()), { nowMs }) { "Output: test" }
        player.addListener(output)
        player.addAnalyticsListener(output.newOutputs)
        player.setMediaItem(MediaItem.fromUri(Uri.fromFile(wavFile())), START_MS)
        player.prepare()
        player.play()
        waitFor { player.isPlaying }
        player.addListener(object : Player.Listener {
            override fun onPlaybackStateChanged(playbackState: Int) {
                states.add(playbackState)
            }
        })
    }

    @After
    fun tearDown() {
        output.release()
        player.release()
    }

    @Test
    fun aLongPauseLetsGoOfTheOutputAndPlayOpensANewOneAtTheSamePlace() {
        val pausedAt = pauseAndSettle()
        idle(FreshAudioOutput.RELEASE_AFTER_MS)
        assertTrue(isAudioOff())
        assertFalse(player.currentTracks.isTypeSelected(C.TRACK_TYPE_AUDIO))
        // Still a paused song for the notification, the widgets and the app.
        // Media3 may say "buffering" for a moment while it drops the track; paused, nobody shows that.
        assertEquals(emptyList<Int>(), states - setOf(Player.STATE_BUFFERING, Player.STATE_READY))
        assertEquals(Player.STATE_READY, player.playbackState)
        assertEquals(pausedAt, player.currentPosition)

        player.play()
        assertFalse(isAudioOff())
        waitFor { player.isPlaying && player.currentTracks.isTypeSelected(C.TRACK_TYPE_AUDIO) }
        assertNull(player.playerError)
        assertTrue("${player.currentPosition} after $pausedAt", player.currentPosition - pausedAt in 0..1_000)
        assertEquals(0, watched.stops)
    }

    @Test
    fun aShortPauseKeepsTheOutput() {
        player.pause()
        nowMs += FreshAudioOutput.RELEASE_AFTER_MS / 2
        idle(FreshAudioOutput.RELEASE_AFTER_MS / 2)
        player.play()
        idle(1)
        assertFalse(isAudioOff())
        assertEquals(0, watched.stops)
    }

    @Test
    fun aPauseTheFrozenAppDidNotNoticeOpensANewOutputToo() = playAfterAFrozenPause(pauseAndSettle())

    @Test
    fun soDoesOneThatBeganWhileTheSongWasLoading() {
        player.seekTo(2 * START_MS)
        player.pause()
        assertEquals(Player.STATE_BUFFERING, player.playbackState)
        waitFor { player.playbackState == Player.STATE_READY }
        settle()
        playAfterAFrozenPause(pausedAt = 2 * START_MS)
    }

    private fun playAfterAFrozenPause(pausedAt: Long) {
        // The phone's clock went on, the app's timers did not.
        nowMs += FreshAudioOutput.RELEASE_AFTER_MS * 10
        player.play()
        // At once, or as soon as the song has loaded if the pause began while it was loading.
        waitFor { watched.stops > 0 }
        assertTrue(player.playWhenReady)
        assertEquals(listOf(pausedAt), watched.preparedAtMs)
        waitFor { player.isPlaying }
        assertTrue("${player.currentPosition} after $pausedAt", player.currentPosition - pausedAt in 0..1_000)
        assertNull(player.playerError)
        idle(1)
        assertEquals(1, watched.stops)
    }

    @Test
    fun anOutputThatStandsStillIsOpenedAgainAndPlaysOn() {
        watched.stoodAtMs = START_MS
        waitFor(20) { watched.stops == 1 }
        assertTrue(player.playWhenReady)
        waitFor { player.isPlaying }
        assertNull(player.playerError)
    }

    /** The queue of last time comes back paused, and its output opens then. */
    @Test
    fun aRestoredQueueThatWaitedLongPlaysOnANewOutput() {
        output.release()
        player.removeListener(output)
        player.pause()
        player.stop()
        output = FreshAudioOutput(watched, Handler(Looper.getMainLooper()), { nowMs }) { "Output: test" }
        player.addListener(output)
        player.addAnalyticsListener(output.newOutputs)
        player.prepare()
        waitFor { player.playbackState == Player.STATE_READY }
        settle()
        val openedBefore = outputs.opened.get()
        nowMs += FreshAudioOutput.RELEASE_AFTER_MS * 10
        player.play()
        waitFor { outputs.opened.get() > openedBefore }
        waitFor { player.isPlaying }
        idle(100)
        assertEquals(openedBefore + 1, outputs.opened.get())
    }

    /** Its loading opened an output already, seconds ago at most. */
    @Test
    fun playWhileTheNextPlaceLoadsUsesTheOutputOfThatLoading() {
        pauseAndSettle()
        nowMs += FreshAudioOutput.RELEASE_AFTER_MS * 10
        val openedBefore = outputs.opened.get()
        player.seekTo(2 * START_MS)
        player.play()
        assertEquals(Player.STATE_BUFFERING, player.playbackState)
        waitFor { player.isPlaying }
        idle(100)
        waitFor { player.isPlaying }
        assertEquals(openedBefore + 1, outputs.opened.get())
        assertEquals(0, watched.stops)
    }

    /** With the output let go, the song must not run on in silence before the new one is there. */
    @Test
    fun playWhileLoadingAfterTheOutputWasLetGoOpensOneOutput() {
        pauseAndSettle()
        idle(FreshAudioOutput.RELEASE_AFTER_MS)
        assertTrue(isAudioOff())
        val openedBefore = outputs.opened.get()
        player.seekTo(2 * START_MS)
        player.play()
        assertEquals(Player.STATE_BUFFERING, player.playbackState)
        assertFalse(isAudioOff())
        waitFor { player.isPlaying && player.currentTracks.isTypeSelected(C.TRACK_TYPE_AUDIO) }
        idle(100)
        assertEquals(openedBefore + 1, outputs.opened.get())
        assertEquals(0, watched.stops)
    }

    /** A slow memory card: each loading takes longer than the pause that needs a new output. */
    @Test
    fun aSlowLoadingIsNotAPauseThatOpensTheOutputAgainAndAgain() {
        pauseAndSettle()
        nowMs += FreshAudioOutput.RELEASE_AFTER_MS * 10
        player.addListener(object : Player.Listener {
            override fun onPlaybackStateChanged(playbackState: Int) {
                if (playbackState == Player.STATE_BUFFERING) nowMs += 2 * FreshAudioOutput.RELEASE_AFTER_MS
            }
        })
        player.play()
        waitFor { watched.stops > 0 }
        repeat(200) { player.step(5) }
        assertEquals(1, watched.stops)
        assertTrue(player.isPlaying)
    }

    private fun pauseAndSettle(): Long {
        player.pause()
        settle()
        return player.currentPosition
    }

    private fun isAudioOff() = C.TRACK_TYPE_AUDIO in player.trackSelectionParameters.disabledTrackTypes

    private fun idle(ms: Long) {
        player.step(ms)
        settle()
    }

    /** Lets the player's thread and the main one answer each other. */
    private fun settle() = repeat(20) { player.step(1) }

    private fun waitFor(stepMs: Long = 5, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: state ${player.playbackState}, ${player.playerError}" }
            player.step(stepMs)
        }
    }

    /** Silence: 8 kHz, mono, 16 bits. */
    private fun wavFile(): File {
        val dataSize = LENGTH_S * 16_000
        val bytes = ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(8_000).putInt(16_000).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(dataSize).array()
        return File(temp.root, "silence.wav").apply { writeBytes(bytes) }
    }

    private companion object {
        const val LENGTH_S = 200
        const val START_MS = 42_000L
    }
}
