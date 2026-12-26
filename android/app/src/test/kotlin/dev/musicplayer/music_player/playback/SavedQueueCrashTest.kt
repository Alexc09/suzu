package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.Intent
import android.content.pm.ProviderInfo
import android.os.Looper
import android.provider.MediaStore
import android.view.KeyEvent
import androidx.media3.common.Player
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import com.google.common.util.concurrent.MoreExecutors
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.widget.PlayerWidgetState
import dev.musicplayer.music_player.widget.PlayerWidgetUpdater
import dev.musicplayer.music_player.widget.WidgetActionReceiver
import dev.musicplayer.music_player.widget.WidgetStartToken
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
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
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.annotation.Config
import org.robolectric.util.ReflectionHelpers

/**
 * A song of the saved queue ends the whole app while the player opens it, at every start. The queue
 * is songs 3, 1 and 2 of [CarTestKit], at song 1. Without a file in [PhoneSongs] a song stays loading.
 */
@RunWith(RobolectricTestRunner::class)
@Config(shadows = [ClockedAudioTrack::class, OpenFileSizes::class])
class SavedQueueCrashTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val queueFile = File(context.noBackupFilesDir, "saved_queue.json")
    private val triesFile = File(context.noBackupFilesDir, "saved_queue.json.tries")
    private val queue = SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_ALL)
    private val crashed = mutableListOf<ServiceController<PlaybackService>>()
    private var service: ServiceController<PlaybackService>? = null
    private val store get() = SavedQueueStore.inThisProcess(context)
    private val player get() = ReflectionHelpers.getField<MediaSession>(service!!.get(), "session").player

    @Before
    fun setUp() {
        forgetStores()
        PhoneSongs.songs = CarTestKit.songs
        PhoneSongs.files.clear()
        Robolectric.buildContentProvider(PhoneSongs::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
        save(queue)
    }

    @After
    fun tearDown() {
        service?.destroy()
        crashed.forEach { it.destroy() }
        val drawn = CountDownLatch(1)
        PlayerWidgetUpdater.inThisProcess(context).redraw(drawn::countDown)
        drawn.await(5, TimeUnit.SECONDS)
        PhoneSongs.files.clear()
        forgetStores()
    }

    private fun forgetStores() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(PlayerWidgetUpdater::class.java, "shared", null)
    }

    private fun save(saved: SavedQueue?) {
        store.save(saved)
        settle()
    }

    /** The store's thread has done its work, and the main thread what came of it. */
    private fun settle() {
        mainLooper.idle()
        store.read {}.get()
        mainLooper.idle()
        store.read {}.get()
    }

    private fun startService() {
        service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
    }

    private fun openApp(): Boolean {
        startService()
        val restored = SavedQueueRestoreLink.inThisProcess.restorePaused()
        settle()
        return restored.get()
    }

    /** The process is gone without a word: nothing of it is told, and the next one starts with new objects. */
    private fun crash() {
        settle()
        crashed += service!!
        service = null
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        // Media3 refuses a second session with the same id in one process.
        ReflectionHelpers.getStaticField<MutableMap<*, *>>(MediaSession::class.java, "SESSION_ID_TO_SESSION_MAP").clear()
    }

    private fun crashWhileTheSongOpens() {
        assertTrue(openApp())
        crash()
    }

    /** What [count] processes leave that crashed while the song opened. */
    private fun leaveTries(count: Int) = repeat(count) {
        SavedQueueStore(queueFile, MoreExecutors.newDirectExecutorService()).beginTry()
    }

    private fun songIds() = List(player.mediaItemCount) { player.getMediaItemAt(it).mediaId }

    private fun assertEverythingIsBack() {
        assertEquals(listOf("3", "1", "2"), songIds())
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(61_000, player.currentPosition)
        assertEquals(Player.REPEAT_MODE_ALL, player.repeatMode)
        assertFalse(player.playWhenReady)
    }

    private fun waitFor(what: String, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: $what; state ${player.playbackState}, ${player.playerError}" }
            mainLooper.idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(5)
        }
    }

    @Test
    fun afterTwoCrashesTheQueueComesBackAtTheNextSong() {
        crashWhileTheSongOpens()
        crashWhileTheSongOpens()

        assertTrue(openApp())
        assertEquals(listOf("3", "2"), songIds())
        assertEquals("the next song", 1, player.currentMediaItemIndex)
        assertEquals("from its beginning", 0, player.currentPosition)
        assertEquals(Player.REPEAT_MODE_ALL, player.repeatMode)
        assertFalse("paused", player.playWhenReady)
        assertEquals("the count starts anew", 1, triesFile.length())

        // The next song may crash too.
        crash()
        crashWhileTheSongOpens()
        assertTrue(openApp())
        assertEquals(listOf("3"), songIds())
    }

    @Test
    fun afterOneCrashEverythingIsBackAsBefore() {
        crashWhileTheSongOpens()
        assertTrue(openApp())
        assertEverythingIsBack()
        assertEquals("noted before the song opens", 2, triesFile.length())
    }

    @Test
    fun aQueueOfOneSongOpensEmptyAfterTwoCrashes() {
        save(SavedQueue(listOf(1), 0, 61_000, Player.REPEAT_MODE_OFF))
        crashWhileTheSongOpens()
        crashWhileTheSongOpens()
        assertFalse(openApp())
        assertEquals(0, player.mediaItemCount)
        assertFalse(queueFile.exists())
        assertFalse(triesFile.exists())
    }

    private fun openAppUntilTheSongIsReady() {
        assertTrue(openApp())
        waitFor("the song") { player.playbackState == Player.STATE_READY }
        settle()
    }

    private fun putSongOneOnThePhone() {
        PhoneSongs.files[101] = temp.newFile().also { it.writeBytes(PlainMp4.silence(seconds = 200, rate = 8_000)) }
    }

    /** The player still decodes and loads then, near the song's end also the next song. */
    @Test
    fun aCrashInTheSecondsAfterTheSongIsReadyCountsToo() {
        putSongOneOnThePhone()
        repeat(2) {
            openAppUntilTheSongIsReady()
            crash()
        }
        assertTrue(openApp())
        assertEquals(listOf("3", "2"), songIds())
    }

    @Test
    fun aSongThatOpensTakesTheMarkAwayAfterThreeSeconds() {
        putSongOneOnThePhone()
        leaveTries(1)
        openAppUntilTheSongIsReady()
        assertEquals("not at once", 2, triesFile.length())
        mainLooper.idleFor(3, TimeUnit.SECONDS)
        settle()
        assertFalse(triesFile.exists())
        assertFalse("still paused", player.playWhenReady)

        // Whatever ends the app later says nothing about the song.
        crash()
        PhoneSongs.files.clear()
        crashWhileTheSongOpens()
        assertTrue(openApp())
        assertEverythingIsBack()
    }

    @Test
    fun aSongThatFailsInTheUsualWayTakesTheMarkAway() {
        PhoneSongs.files[101] = temp.newFile().also { it.writeBytes(ByteArray(3_000)) }
        leaveTries(1)
        assertTrue(openApp())
        waitFor("the skip") { player.currentMediaItemIndex == 2 }
        settle()
        assertFalse(triesFile.exists())
        assertEquals("the song stays in the queue", listOf("3", "1", "2"), songIds())
    }

    @Test
    fun anotherSongOfTheUserTakesTheMarkAwayAndNewTitlesDoNot() {
        assertTrue(openApp())
        player.replaceMediaItem(1, player.getMediaItemAt(1).buildUpon().build())
        settle()
        assertEquals("still the same song", 1, triesFile.length())

        player.setMediaItem(LibrarySongItem.of(AppLanguage.inThisProcess(context), CarTestKit.songs[3]))
        settle()
        assertFalse(triesFile.exists())
    }

    @Test
    fun theUsersOwnQueueForgetsTheCrashOfAnEarlierStart() {
        leaveTries(1)
        startService()
        player.setMediaItem(LibrarySongItem.of(AppLanguage.inThisProcess(context), CarTestKit.songs[3]))
        settle()
        assertFalse(triesFile.exists())
    }

    @Test
    fun theUsualEndOfTheServiceTakesTheMarkAway() {
        assertTrue(openApp())
        service!!.destroy()
        service = null
        settle()
        assertFalse(triesFile.exists())
        assertEquals(queue, store.read { it }.get())
    }

    /** Android starts the crashed service again by itself, and ends it when nobody uses it. */
    @Test
    fun aServiceThatPutNothingBackKeepsTheMark() {
        leaveTries(1)
        startService()
        service!!.destroy()
        service = null
        settle()
        assertEquals(1, triesFile.length())
    }

    @Test
    fun aSecondRestoreInTheSameStartCountsOnce() {
        startService()
        val first = SavedQueueRestoreLink.inThisProcess.restorePaused()
        val second = SavedQueueRestoreLink.inThisProcess.restorePaused()
        settle()
        assertTrue(first.get())
        assertFalse(second.get())
        assertEverythingIsBack()
        assertEquals("the first one still opens its song", 1, triesFile.length())
    }

    private fun send(intent: Intent) {
        startService()
        service!!.withIntent(intent).startCommand(0, 1)
        settle()
    }

    private fun key(keyCode: Int) = send(
        Intent(Intent.ACTION_MEDIA_BUTTON)
            .setClass(context, PlaybackService::class.java)
            .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode)),
    )

    private fun widget(action: String) =
        send(Intent(action).putExtra(WidgetActionReceiver.EXTRA_TOKEN, WidgetStartToken.issue()))

    @Test
    fun everyWayBackToTheQueueLeavesTheSongOutAndMarksItsTry() {
        val ways = mapOf<String, () -> Unit>(
            "the app" to { openApp() },
            "Play on the card or a headset" to { key(KeyEvent.KEYCODE_MEDIA_PLAY) },
            "Next on the card or a headset" to { key(KeyEvent.KEYCODE_MEDIA_NEXT) },
            "Previous on the card or a headset" to { key(KeyEvent.KEYCODE_MEDIA_PREVIOUS) },
            "Play on a widget" to { widget(WidgetActionReceiver.ACTION_PLAY) },
            "Next on a widget" to { widget(WidgetActionReceiver.ACTION_NEXT) },
            "Previous on a widget" to { widget(WidgetActionReceiver.ACTION_PREVIOUS) },
        )
        for ((name, comeBack) in ways) {
            save(null)
            save(queue)
            leaveTries(2)
            comeBack()
            assertEquals(name, listOf("3", "2"), songIds())
            assertEquals(name, 1, triesFile.length())
            service!!.destroy()
            service = null
            settle()
        }
    }

    @Test
    fun theWidgetsShowTheSongThatPlayGoesOnWith() {
        leaveTries(2)
        val library = CarLibraryStore.inThisProcess(context).current()
        val state = PlayerWidgetUpdater.inThisProcess(context).stateFor(library) as PlayerWidgetState.Song
        assertEquals("Ember Road", state.title)
        assertEquals(0, state.progress)
    }

    @Test
    fun theSongIsLeftOutWhereverItStandsInTheQueue() {
        val twice = SavedQueue(listOf(1, 2, 1, 3), 2, 5_000, Player.REPEAT_MODE_OFF)
        assertEquals(SavedQueue(listOf(2, 3), 1, 0, Player.REPEAT_MODE_OFF), twice.withoutCurrentSong())
        val last = SavedQueue(listOf(2, 3, 1), 2, 5_000, Player.REPEAT_MODE_OFF)
        assertEquals("none follows", SavedQueue(listOf(2, 3), 1, 0, Player.REPEAT_MODE_OFF), last.withoutCurrentSong())
        assertNull(SavedQueue(listOf(1, 1), 0, 0, Player.REPEAT_MODE_OFF).withoutCurrentSong())
    }
}
