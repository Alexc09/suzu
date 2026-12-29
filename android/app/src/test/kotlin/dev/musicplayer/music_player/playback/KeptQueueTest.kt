package dev.musicplayer.music_player.playback

import android.app.ActivityManager
import android.app.Application
import android.app.ApplicationExitInfo
import android.content.Intent
import android.content.pm.ProviderInfo
import android.os.Looper
import android.provider.MediaStore
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import com.google.common.util.concurrent.MoreExecutors
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.widget.PlayerWidgetUpdater
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.runBlocking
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
import org.robolectric.shadows.ShadowActivityManager.ApplicationExitInfoBuilder
import org.robolectric.util.ReflectionHelpers

/** Settings › Playback › "Keep the queue": closing the app no longer forgets the queue. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class KeptQueueTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Application>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val store by lazy {
        SavedQueueStore(File(folder.root, "queue.json"), MoreExecutors.newDirectExecutorService())
    }
    private var isKept = true
    private val player by lazy { ExoPlayer.Builder(context).build() }
    private val keeper by lazy { SavedQueueKeeper(player, { it < 0 }, store::save, { isKept }) }
    private var service: ServiceController<PlaybackService>? = null
    private val savedQueue = SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_ALL)

    @Before
    fun setUp() = forgetStores()

    @After
    fun tearDown() {
        player.release()
        service?.destroy()
        // The last drawing of the widgets, on their own thread, reads the library.
        val drawn = CountDownLatch(1)
        PlayerWidgetUpdater.inThisProcess(context).redraw(drawn::countDown)
        drawn.await(5, TimeUnit.SECONDS)
        SavedQueueRestoreLink.inThisProcess.isSwipedAway = false
        runBlocking { PlaybackChoicesStore.inThisProcess(context).save(PlaybackChoices()) }
        forgetStores()
    }

    private fun forgetStores() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(PlaybackChoicesStore::class.java, "instance", null)
        ReflectionHelpers.setStaticField(PlayerWidgetUpdater::class.java, "shared", null)
    }

    private fun saved(): SavedQueue? = store.read { it }.get()

    private fun load(vararg songIds: Long, at: Int = 0, positionMs: Long = 0) {
        player.addListener(keeper)
        player.setMediaItems(
            songIds.map { MediaItem.Builder().setMediaId("$it").setUri("content://media/$it").build() },
            at,
            positionMs,
        )
        player.prepare()
        mainLooper.idle()
    }

    private fun dismissCard() {
        keeper.onStoppedByController()
        player.stop()
        mainLooper.idle()
    }

    @Test
    fun theQueueStaysAfterTheCardIsDismissedAndAfterASwipe() {
        load(3, 1, 2, at = 1, positionMs = 61_000)
        val queue = SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_OFF)
        dismissCard()
        assertEquals("dismissed", queue, saved())
        keeper.end(isSwipedAway = true)
        assertEquals("swiped away", queue, saved())
    }

    @Test
    fun aQueueEmptiedAfterTheCardWasDismissedStaysEmpty() {
        load(1, 2)
        dismissCard()
        player.clearMediaItems()
        mainLooper.idle()
        assertNull(saved())
        keeper.end(isSwipedAway = true)
        assertNull(saved())
    }

    @Test
    fun closingAndTurningThePhoneOffSaveTheExactPlaceOfASongThatPlaysOn() {
        load(1, 2, at = 1, positionMs = 40_000)
        // As after a song that played on for a while, which saves nothing.
        val older = SavedQueue(listOf(1, 2), 0, 0, Player.REPEAT_MODE_OFF)
        val exact = SavedQueue(listOf(1, 2), 1, 40_000, Player.REPEAT_MODE_OFF)
        store.save(older)
        keeper.onShutdown()
        assertEquals(exact, saved())
        store.save(older)
        keeper.end(isSwipedAway = true)
        assertEquals(exact, saved())

        isKept = false
        store.save(older)
        keeper.onShutdown()
        assertEquals("as before with the switch off", older, saved())
    }

    @Test
    fun anOpenedFileIsNotSaved() {
        load(-1)
        dismissCard()
        keeper.end(isSwipedAway = true)
        assertNull(saved())
    }

    @Test
    fun switchedOnAfterTheCardWasDismissedTheQueueStays() {
        isKept = false
        load(1, 2, at = 1, positionMs = 7_000)
        dismissCard()
        assertNull(saved())
        isKept = true
        keeper.end(isSwipedAway = true)
        assertEquals(SavedQueue(listOf(1, 2), 1, 7_000, Player.REPEAT_MODE_OFF), saved())
    }

    private fun startApp(isKept: Boolean) {
        runBlocking { PlaybackChoicesStore.inThisProcess(context).save(PlaybackChoices(isKeepQueueOn = isKept)) }
        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
        PhoneSongs.songs = CarTestKit.songs
        Robolectric.buildContentProvider(PhoneSongs::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        savedByTheApp(savedQueue)
        startService()
    }

    private fun startService() {
        service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
    }

    private fun savedByTheApp(queue: SavedQueue) = SavedQueueStore.inThisProcess(context).run {
        save(queue)
        read {}.get()
    }

    private fun savedByTheApp(): SavedQueue? = SavedQueueStore.inThisProcess(context).read { it }.get()

    private fun restoreForApp(): Boolean {
        val restored = SavedQueueRestoreLink.inThisProcess.restorePaused()
        SavedQueueStore.inThisProcess(context).read {}.get()
        mainLooper.idle()
        return restored.get()
    }

    private fun sessionPlayer(): Player = ReflectionHelpers.getField<MediaSession>(service!!.get(), "session").player

    /** A new process, with only what is on the disk. */
    private fun endProcess() {
        service!!.destroy()
        service = null
        forgetStores()
    }

    @Test
    fun theAppOpensOnTheSameQueuePausedAfterASwipeOrADismissedCard() {
        startApp(isKept = true)
        for (close in listOf({ service!!.get().onTaskRemoved(null) }, { sessionPlayer().stop() })) {
            assertTrue(restoreForApp())
            close()
            mainLooper.idle()
            endProcess()
            startService()
        }
        assertTrue(restoreForApp())
        val player = sessionPlayer()
        assertEquals(listOf("3", "1", "2"), List(player.mediaItemCount) { player.getMediaItemAt(it).mediaId })
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(61_000, player.currentPosition)
        assertEquals(Player.REPEAT_MODE_ALL, player.repeatMode)
        assertFalse(player.playWhenReady)
    }

    private fun swipedAwayWithoutAWordToTheApp() =
        shadowOf(context.getSystemService(ActivityManager::class.java)).addApplicationExitInfo(
            ApplicationExitInfoBuilder.newBuilder()
                .setProcessName(context.packageName)
                .setReason(ApplicationExitInfo.REASON_USER_REQUESTED)
                .setDescription("[REMOVE TASK] remove task")
                .setTimestamp(System.currentTimeMillis() + 60_000)
                .build(),
        )

    @Test
    fun aSwipeThatEndedTheProcessKeepsTheQueue() {
        startApp(isKept = true)
        endProcess()
        swipedAwayWithoutAWordToTheApp()
        assertEquals(savedQueue, savedByTheApp())
    }

    @Test
    fun switchedOffASwipeThatEndedTheProcessForgetsTheQueue() {
        startApp(isKept = false)
        endProcess()
        swipedAwayWithoutAWordToTheApp()
        assertNull(savedByTheApp())
    }

    @Test
    fun theServiceHearsThatThePhoneTurnsOffUntilItEnds() {
        startApp(isKept = true)
        assertTrue(restoreForApp())
        savedByTheApp(savedQueue.copy(positionMs = 0))
        context.sendBroadcast(Intent(Intent.ACTION_SHUTDOWN))
        mainLooper.idle()
        assertEquals(savedQueue, savedByTheApp())

        endProcess()
        assertTrue(shadowOf(context).registeredReceivers.none { it.broadcastReceiver is ShutdownListener })
    }
}
