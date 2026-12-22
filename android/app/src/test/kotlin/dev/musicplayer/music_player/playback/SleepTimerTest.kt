package dev.musicplayer.music_player.playback

import android.content.Context
import android.media.AudioManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.time.Duration
import java.util.concurrent.TimeUnit
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.util.ReflectionHelpers

@RunWith(RobolectricTestRunner::class)
class SleepTimerTest {
    @get:Rule
    val folder = TemporaryFolder()

    private class FakeTarget : FadeTarget {
        override var isPlaying = true
        override var playWhenReady = true
        override val positionMs = 0L
        override val durationMs: Long? = 200_000L
        override val hasNextSong = true
        var pauses = 0
        var heardVolume = 1f

        override fun setVolume(volume: Float) {
            heardVolume = volume
        }

        override fun play() {
            playWhenReady = true
            isPlaying = true
        }

        override fun pause() {
            pauses++
            playWhenReady = false
            isPlaying = false
        }
    }

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val handler = Handler(Looper.getMainLooper())
    private val target = FakeTarget()
    private var sleptMs = 0L
    private val told = mutableListOf<SleepTimerStatus>()
    private val fader = PlaybackFader(target, handler, SystemClock::uptimeMillis) { PlaybackChoices() }
    private val player = ExoPlayer.Builder(context).build()
    private val timer = SleepTimer(
        player,
        fader,
        handler,
        nowMs = { SystemClock.uptimeMillis() + sleptMs },
        setPauseAtEndOfSong = { player.pauseAtEndOfMediaItems = it },
        onChanged = told::add,
    )

    @After
    fun tearDown() = player.release()

    private fun pass(minutes: Long = 0, seconds: Long = 0) =
        mainLooper.idleFor(Duration.ofSeconds(minutes * 60 + seconds))

    @Test
    fun afterTheMinutesTheMusicFadesOutOverFiveSecondsAndPauses() {
        timer.startMinutes(30)
        pass(minutes = 12)
        assertEquals(SleepTimerStatus.AfterMinutes(30, 18 * 60_000L), timer.status)
        pass(minutes = 18, seconds = 2)
        assertTrue("fading", target.isPlaying && target.heardVolume < 1f)
        assertEquals(SleepTimerStatus.Off, timer.status)
        pass(seconds = 4)
        assertFalse(target.isPlaying)
        assertEquals(listOf(SleepTimerStatus.AfterMinutes(30, 30 * 60_000L), SleepTimerStatus.Off), told)
    }

    @Test
    fun aNewTimerReplacesTheOldOneAndTurnOffEndsIt() {
        timer.startMinutes(15)
        pass(minutes = 10)
        timer.startMinutes(30)
        pass(minutes = 29)
        assertTrue(target.isPlaying)
        timer.turnOff()
        pass(minutes = 5)
        assertTrue(target.isPlaying)
        assertEquals(SleepTimerStatus.Off, told.last())
    }

    @Test
    fun aNewTimerDuringTheFadeKeepsTheMusicOn() {
        timer.startMinutes(15)
        pass(minutes = 15, seconds = 3)
        timer.startMinutes(30)
        pass(seconds = 10)
        assertTrue(target.isPlaying)
        assertEquals(1f, target.heardVolume, 0f)
    }

    @Test
    fun aTimerThatRanOutWhileThePhoneSleptLeavesTheNextPlayAlone() {
        timer.startMinutes(30)
        target.pause() // By hand, before the time is over.
        timer.onIsPlayingChanged(false)
        sleptMs = 8 * 60 * 60_000L
        target.play()
        timer.onIsPlayingChanged(true)
        pass(minutes = 60)
        assertTrue(target.isPlaying)
        assertEquals(SleepTimerStatus.Off, told.last())
    }

    @Test
    fun theAppSeesATimerThatRanOutWhileThePhoneSleptAsOff() {
        timer.startMinutes(30)
        sleptMs = 8 * 60 * 60_000L
        assertEquals(SleepTimerStatus.Off, timer.status)
    }

    @Test
    fun afterASleepWithTheMusicPausedTheTimerIsStillOnTime() {
        timer.startMinutes(30)
        target.pause()
        timer.onIsPlayingChanged(false)
        sleptMs = 20 * 60_000L
        target.play()
        timer.onIsPlayingChanged(true)
        pass(minutes = 9)
        assertTrue(target.isPlaying)
        pass(minutes = 1, seconds = 6)
        assertFalse(target.isPlaying)
    }

    @Test
    fun endOfSongWithoutASongDoesNothing() {
        timer.startEndOfSong()
        assertEquals(SleepTimerStatus.Off, timer.status)
        assertTrue(told.isEmpty())
    }

    /** The service alone, as after the app was swiped away: no Flutter, no bridge. */
    @Test
    fun theServiceStopsTheMusicByItself() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        val service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
        try {
            val session = ReflectionHelpers.getField<androidx.media3.session.MediaSession>(service.get(), "session")
            session.player.setMediaItem(MediaItem.Builder().setMediaId("1").setUri("content://media/1").build())
            session.player.play()
            val timer = SleepControlsLink.inThisProcess
            timer.startMinutes(30)
            service.get().onTaskRemoved(null)
            pass(minutes = 29)
            assertTrue(session.player.playWhenReady)
            assertEquals(SleepTimerStatus.AfterMinutes(30, 60_000), timer.status)
            pass(minutes = 1, seconds = 6)
            assertFalse(session.player.playWhenReady)
            timer.startMinutes(30)
        } finally {
            service.destroy()
        }
        assertEquals("ends with the service", SleepTimerStatus.Off, SleepControlsLink.inThisProcess.status)
    }

    // "End of this song", with the real player and short silent songs.

    private fun withPlayingSongs(count: Int, test: (Player, SleepControls) -> Unit) {
        val store = PlaybackChoicesStore(context.getSharedPreferences("sleep_test", Context.MODE_PRIVATE))
        val extras = PlaybackExtras(player, store, context.getSystemService(AudioManager::class.java)) {}
        extras.start()
        val uri = Uri.fromFile(oneSecondOfSilence())
        player.setMediaItems(List(count) { MediaItem.Builder().setMediaId("${it + 1}").setUri(uri).build() })
        player.prepare()
        extras.sessionPlayer.play()
        waitFor("the sound") { player.isPlaying }
        try {
            test(extras.sessionPlayer, SleepControlsLink.inThisProcess)
        } finally {
            extras.release()
        }
    }

    @Test
    fun afterTheEndOfTheSongTheTimerIsOffAndPlayGoesOnWithTheNextSong() = withPlayingSongs(2) { player, timer ->
        timer.startEndOfSong()
        assertEquals(SleepTimerStatus.EndOfSong, timer.status)
        waitFor("the pause at the end") { !player.playWhenReady }
        assertEquals("still on the song that ended", 0, player.currentMediaItemIndex)
        assertEquals(SleepTimerStatus.Off, timer.status)
        player.play()
        waitFor("song 2") { player.currentMediaItemIndex == 1 && player.isPlaying }
        waitFor("the end of song 2") { player.playbackState == Player.STATE_ENDED }
    }

    @Test
    fun onRepeatOneTheTimerIsOffAfterTheSong() = withPlayingSongs(1) { player, timer ->
        player.repeatMode = Player.REPEAT_MODE_ONE
        timer.startEndOfSong()
        waitFor("the pause at the end") { !player.playWhenReady }
        assertEquals(SleepTimerStatus.Off, timer.status)
        player.play()
        waitFor("the song again") { player.isPlaying && player.currentPosition in 1..500 }
    }

    @Test
    fun afterTheLastSongTheTimerIsOff() = withPlayingSongs(1) { player, timer ->
        timer.startEndOfSong()
        waitFor("the end") { player.playbackState == Player.STATE_ENDED }
        assertEquals(SleepTimerStatus.Off, timer.status)
    }

    @Test
    fun skippingTheSongStopsTheMusicAtOnceAndPlayGoesOn() = withPlayingSongs(3) { player, timer ->
        timer.startEndOfSong()
        player.seekToNext()
        assertFalse(player.playWhenReady)
        assertEquals(SleepTimerStatus.Off, timer.status)
        player.play()
        waitFor("song 3, with no pause at the end of song 2") { player.currentMediaItemIndex == 2 }
    }

    private fun waitFor(what: String, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: $what" }
            mainLooper.idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(5)
        }
    }

    private fun oneSecondOfSilence(): File {
        val size = 16_000
        val bytes = ByteBuffer.allocate(44 + size).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + size).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(8_000).putInt(16_000).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(size).array()
        return File(folder.root, "silence.wav").apply { writeBytes(bytes) }
    }
}
