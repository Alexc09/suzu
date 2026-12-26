package dev.musicplayer.music_player.playback

import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.SimpleBasePlayer
import androidx.media3.common.util.UnstableApi
import com.google.common.util.concurrent.MoreExecutors
import java.io.File
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/** When a restored song counts as opened well. The player only says what a test tells it to. */
@OptIn(UnstableApi::class) // SimpleBasePlayer
@RunWith(RobolectricTestRunner::class)
class SavedQueueTryTest {
    @get:Rule
    val folder = TemporaryFolder()

    private class ToldPlayer : SimpleBasePlayer(Looper.getMainLooper()) {
        private var state = State.Builder()
            .setAvailableCommands(Player.Commands.Builder().addAllCommands().build())
            .build()

        override fun getState(): State = state

        fun tell(playbackState: Int, isLoading: Boolean, songCount: Int) {
            state = state.buildUpon()
                .setPlaylist(List(songCount) { MediaItemData.Builder(it).setMediaItem(item(it)).build() })
                .setPlaybackState(playbackState)
                .setIsLoading(isLoading)
                .build()
            invalidateState()
        }

        private fun item(place: Int) = MediaItem.Builder().setMediaId("$place").build()
    }

    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val marks by lazy { File(folder.root, "queue.json.tries") }
    private val player = ToldPlayer()

    private fun beginTry() {
        val store = SavedQueueStore(File(folder.root, "queue.json"), MoreExecutors.newDirectExecutorService())
        val savedQueueTry = SavedQueueTry(player, store)
        player.addListener(savedQueueTry)
        store.beginTry()
        savedQueueTry.begin()
    }

    private fun tell(playbackState: Int, isLoading: Boolean = true, songCount: Int = 2) {
        player.tell(playbackState, isLoading, songCount)
        mainLooper.idle()
    }

    private fun pass(timeMs: Long) = mainLooper.idleFor(timeMs, TimeUnit.MILLISECONDS)

    @Test
    fun aPausedLongSongThatStillLoadsIsFineAfterThreeSeconds() {
        beginTry()
        tell(Player.STATE_BUFFERING)
        pass(10_000)
        assertTrue("never ready", marks.exists())
        tell(Player.STATE_READY)
        pass(2_900)
        assertTrue("too early", marks.exists())
        pass(100)
        assertFalse(marks.exists())
    }

    @Test
    fun aShortStopToLoadDoesNotStartTheThreeSecondsAnew() {
        beginTry()
        tell(Player.STATE_READY)
        pass(2_000)
        tell(Player.STATE_BUFFERING)
        tell(Player.STATE_READY)
        pass(1_000)
        assertFalse(marks.exists())
    }

    @Test
    fun aPlayerThatLoadsAfterThreeSecondsIsFineWhenItIsReadyAgain() {
        beginTry()
        tell(Player.STATE_READY)
        tell(Player.STATE_BUFFERING)
        pass(5_000)
        assertTrue(marks.exists())
        tell(Player.STATE_READY)
        assertFalse(marks.exists())
    }

    @Test
    fun theLastSongIsFineOnceLoadingStops() {
        beginTry()
        tell(Player.STATE_READY, songCount = 1)
        assertTrue(marks.exists())
        tell(Player.STATE_READY, isLoading = false, songCount = 1)
        assertFalse(marks.exists())
    }

    /** The player opens the next song a moment later, and that one may crash as well. */
    @Test
    fun aStopBeforeTheNextSongLoadsIsNotEnough() {
        beginTry()
        tell(Player.STATE_READY)
        tell(Player.STATE_READY, isLoading = false)
        assertTrue(marks.exists())
        pass(3_000)
        assertFalse(marks.exists())
    }
}
