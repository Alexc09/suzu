package dev.musicplayer.music_player.playback

import android.os.Handler
import android.os.Looper
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import java.lang.reflect.Proxy
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** When [EdgeSilenceSkipper] switches silence skipping, on a player whose place the test sets. */
@RunWith(RobolectricTestRunner::class)
class EdgeSilenceTest {
    private var positionMs = 0L
    private var isPlaying = true
    private var skipsSilence = false
    private var nowMs = 100_000L
    private var speed = 1f

    private val player = Proxy.newProxyInstance(ExoPlayer::class.java.classLoader, arrayOf(ExoPlayer::class.java)) { _, method, args ->
        when (method.name) {
            "getCurrentPosition" -> positionMs
            "getDuration" -> SONG_MS
            "isPlaying" -> isPlaying
            "getPlaybackParameters" -> PlaybackParameters(speed)
            "getSkipSilenceEnabled" -> skipsSilence
            "setSkipSilenceEnabled" -> {
                skipsSilence = args[0] as Boolean
                null
            }
            else -> error("not used: ${method.name}")
        }
    } as ExoPlayer

    private val skipper = EdgeSilenceSkipper(player, Handler(Looper.getMainLooper()), { nowMs }, { true })

    private fun startSong(reason: Int, atMs: Long = 0) {
        positionMs = atMs
        skipper.onMediaItemTransition(null, reason)
    }

    private fun playTo(ms: Long) {
        nowMs += ((ms - positionMs) / speed).toLong()
        positionMs = ms
        skipper.update()
    }

    private fun jump(toMs: Long, reason: Int = Player.DISCONTINUITY_REASON_SEEK) {
        val from = placeAt(positionMs)
        positionMs = toMs
        skipper.onPositionDiscontinuity(from, placeAt(toMs), reason)
    }

    private fun placeAt(ms: Long) = Player.PositionInfo(null, 0, null, null, 0, ms, ms, -1, -1)

    private fun setPlaying(isPlaying: Boolean) {
        this.isPlaying = isPlaying
        skipper.onIsPlayingChanged(isPlaying)
    }

    /** Media3 skips [ms] of quiet, and says so. */
    private fun skip(ms: Long) {
        nowMs += 100
        jump(positionMs + ms, Player.DISCONTINUITY_REASON_SILENCE_SKIP)
    }

    @Test
    fun aJumpBackToTheStartSkipsTheQuietStartAgain() {
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)
        assertTrue(skipsSilence)
        playTo(30_000)
        assertFalse(skipsSilence)

        jump(0)
        assertTrue(skipsSilence)
        repeat(5) { skip(3_000) }
        assertTrue("still quiet at 15 s", skipsSilence)
        playTo(16_500)
        assertFalse("the music plays", skipsSilence)
    }

    @Test
    fun aJumpIntoTheSongDoesNot() {
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)
        jump(60_000)
        assertFalse(skipsSilence)
        jump(20_000)
        assertFalse(skipsSilence)
        // A skip reported late does not start it again.
        skip(200)
        assertFalse(skipsSilence)
    }

    @Test
    fun aJumpBackWhilePausedWaitsForPlay() {
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)
        playTo(30_000)
        setPlaying(false)
        jump(0)
        nowMs += 3_600_000
        skipper.update()
        setPlaying(true)
        assertTrue(skipsSilence)
        skip(5_000)
        assertTrue(skipsSilence)
        playTo(7_000)
        assertFalse(skipsSilence)
    }

    @Test
    fun aJumpBackFromTheEndKeepsSkippingUntilTheMusicStarts() {
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)
        playTo(30_000)
        playTo(SONG_MS - 5_000)
        assertTrue(skipsSilence)
        jump(0)
        assertTrue(skipsSilence)
        playTo(2_500)
        assertFalse(skipsSilence)
    }

    @Test
    fun anotherSongStartsQuietlyOnlyFromItsStart() {
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)
        playTo(30_000)
        // Next: Media3 reports the jump, then the new song.
        jump(0)
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_SEEK)
        assertTrue(skipsSilence)
        playTo(30_000)
        // A song opened in its middle (a saved queue).
        jump(60_000)
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_PLAYLIST_CHANGED, atMs = 60_000)
        assertFalse(skipsSilence)
        // The main thread was busy when the next song began.
        startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO, atMs = 1_200)
        assertTrue(skipsSilence)
    }

    @Test
    fun aLongSkipGoesOnAlthoughMedia3ReportsItOnlyAtItsEnd() {
        for (speed in listOf(0.5f, 1f, 2f)) {
            this.speed = speed
            startSong(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)
            // Four fifths of the silence are left out: the song goes on five times as fast.
            repeat(40) {
                nowMs += 250
                positionMs += (5 * 250 * speed).toLong()
                skipper.update()
                assertTrue("at $positionMs ms, speed $speed", skipsSilence)
            }
            playTo(positionMs + 750)
            playTo(positionMs + 1_500)
            assertFalse("the music plays, speed $speed", skipsSilence)
        }
    }

    private companion object {
        const val SONG_MS = 200_000L
    }
}
