package dev.musicplayer.music_player.playback

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import java.time.Duration

@RunWith(RobolectricTestRunner::class)
class PlaybackFaderTest {
    private class FakeTarget : FadeTarget {
        override var isPlaying = false
        override var playWhenReady = false
        override var positionMs = 0L
        override var durationMs: Long? = 200_000L
        override var hasNextSong = true
        var heardVolume = 1f
        var pauses = 0
        var volumeAtPause = Float.NaN

        /** Like a loaded player: play starts the sound at once. */
        var startsAtOnce = true

        override fun setVolume(volume: Float) {
            heardVolume = volume
        }

        override fun play() {
            playWhenReady = true
            if (startsAtOnce) isPlaying = true
        }

        override fun pause() {
            pauses++
            volumeAtPause = heardVolume
            playWhenReady = false
            isPlaying = false
        }
    }

    private val target = FakeTarget()
    private var choices = PlaybackChoices(songFadeMs = 0, pauseFadeMs = 300)
    private val fader = PlaybackFader(target, Handler(Looper.getMainLooper()), SystemClock::uptimeMillis) { choices }

    private fun advance(ms: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(ms))

    @Test
    fun pauseEasesTheVolumeOutThenPauses() {
        fader.play()
        advance(400)
        assertEquals(1f, target.heardVolume, 0f)
        fader.pause()
        assertTrue(target.isPlaying)
        advance(150)
        assertTrue(target.heardVolume in 0.3f..0.7f)
        assertTrue(target.isPlaying)
        advance(200)
        assertFalse(target.isPlaying)
        assertEquals(1, target.pauses)
        assertEquals(1f, target.heardVolume, 0f) // Ready for the next play.
    }

    @Test
    fun playStartsSilentAndEasesIn() {
        fader.play()
        assertEquals(0f, target.heardVolume, 0.01f)
        advance(150)
        assertTrue(target.heardVolume in 0.3f..0.7f)
        advance(200)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun theVolumeRisesOnlyOnceTheSoundStarts() {
        target.startsAtOnce = false
        fader.play()
        advance(1_000)
        assertEquals(0f, target.heardVolume, 0f)
        target.isPlaying = true
        fader.onIsPlayingChanged(true)
        advance(400)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun playDuringAFadeOutTurnsBackWithoutPausing() {
        fader.play()
        advance(400)
        fader.pause()
        advance(150)
        fader.play()
        advance(400)
        assertTrue(target.isPlaying)
        assertEquals(0, target.pauses)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun withTheFadeOffPauseAndPlayAreAtOnce() {
        choices = choices.copy(pauseFadeMs = 0)
        fader.play()
        assertEquals(1f, target.heardVolume, 0f)
        fader.pause()
        assertFalse(target.isPlaying)
        assertEquals(1, target.pauses)
    }

    @Test
    fun theEndOfASongFadesOutWhenFadeBetweenSongsIsOn() {
        choices = choices.copy(songFadeMs = 2_000)
        fader.play()
        advance(400)
        target.positionMs = 199_500
        fader.refresh()
        assertEquals(0.5f, target.heardVolume, 0.01f)
        // The next song started by itself: it fades in.
        target.positionMs = 0
        fader.onSongChanged(isAutoAdvance = true)
        assertEquals(0f, target.heardVolume, 0.01f)
        target.positionMs = 1_000
        advance(20)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun turningTheSongFadeOffGivesFullVolumeAtOnce() {
        choices = choices.copy(songFadeMs = 6_000)
        fader.play()
        advance(400)
        target.positionMs = 199_000
        fader.refresh()
        assertTrue(target.heardVolume < 1f)
        choices = choices.copy(songFadeMs = 0)
        fader.refresh()
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun theSleepFadeEasesOutThenPausesEvenWithThePauseFadeOff() {
        choices = choices.copy(pauseFadeMs = 0)
        fader.play()
        fader.fadeOutAndPause(1_000)
        assertTrue(target.isPlaying)
        advance(500)
        assertTrue(target.heardVolume in 0.3f..0.7f)
        assertTrue(target.isPlaying)
        advance(600)
        assertFalse(target.isPlaying)
        assertEquals(1, target.pauses)
        // Paused: the volume is back for the next play.
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun aSeekDuringTheSleepFadeDoesNotCutItShort() {
        choices = choices.copy(pauseFadeMs = 0)
        fader.play()
        fader.fadeOutAndPause(1_000)
        advance(300)
        fader.refresh()
        assertTrue(target.isPlaying)
        assertEquals(0, target.pauses)
    }

    @Test
    fun playDuringTheSleepFadeKeepsTheMusicAtFullVolume() {
        choices = choices.copy(pauseFadeMs = 0)
        fader.play()
        fader.fadeOutAndPause(1_000)
        advance(300)
        fader.play()
        advance(1_500)
        assertTrue(target.isPlaying)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun theSleepFadeOfASilentPlayerPausesAtOnce() {
        fader.fadeOutAndPause(1_000)
        assertEquals(1, target.pauses)
    }

    @Test
    fun pauseDuringTheSleepFadePausesWithTheShortFade() {
        fader.play()
        advance(400)
        fader.fadeOutAndPause(5_000)
        advance(1_000)
        fader.pause()
        assertTrue("the short fade first", target.isPlaying)
        advance(350)
        assertFalse(target.isPlaying)
        assertEquals(1, target.pauses)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun theSleepFadeDoesNotDrawOutAPauseThatHasBegun() {
        fader.play()
        advance(400)
        fader.pause()
        advance(100)
        fader.fadeOutAndPause(5_000)
        advance(350)
        assertFalse(target.isPlaying)
        assertEquals(1, target.pauses)
    }

    /** The headphones are pulled out during a fade: Android pauses, the fade is still under way. */
    @Test
    fun playAfterAndroidPausedDuringAFadeStartsTheMusic() {
        for (startFade in listOf({ fader.fadeOutAndPause(5_000) }, { fader.pause() })) {
            fader.play()
            advance(400)
            startFade()
            advance(150)
            target.isPlaying = false
            target.playWhenReady = false
            fader.onIsPlayingChanged(false)
            fader.play()
            advance(400)
            assertTrue(target.isPlaying)
            assertEquals(1f, target.heardVolume, 0f)
        }
    }

    @Test
    fun anImmediatePauseDuringTheSleepFadeIsNotLoudFirst() {
        val stops = listOf(
            { fader.pause() },
            { fader.fadeOutAndPause(0) },
        )
        choices = choices.copy(pauseFadeMs = 0)
        for (stop in stops) {
            fader.play()
            fader.fadeOutAndPause(5_000)
            advance(4_000)
            val quiet = target.heardVolume
            assertTrue(quiet < 0.5f)
            stop()
            assertFalse(target.isPlaying)
            assertEquals("the volume when the pause came", quiet, target.volumeAtPause, 0.01f)
            assertEquals("ready for the next play", 1f, target.heardVolume, 0f)
        }
    }

    @Test
    fun turningTheFadeOffDuringAPauseIsNotLoudFirst() {
        fader.play()
        advance(400)
        fader.pause()
        advance(200)
        val quiet = target.heardVolume
        choices = choices.copy(pauseFadeMs = 0)
        fader.refresh()
        assertFalse(target.isPlaying)
        assertEquals(quiet, target.volumeAtPause, 0.01f)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun goingBackToTheStartOfASongThatBeganByItselfIsHeardAtOnce() {
        choices = PlaybackChoices(songFadeMs = 6_000, pauseFadeMs = 0)
        fader.play()
        fader.onSongChanged(isAutoAdvance = true)
        assertEquals(0f, target.heardVolume, 0f)
        target.positionMs = 90_000
        fader.refresh()
        assertEquals(1f, target.heardVolume, 0f)
        target.positionMs = 0
        fader.onJumpedBack()
        assertEquals(1f, target.heardVolume, 0f)
    }
}
