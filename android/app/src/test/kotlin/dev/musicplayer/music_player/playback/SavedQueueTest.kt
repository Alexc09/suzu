package dev.musicplayer.music_player.playback

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.ProviderInfo
import android.database.Cursor
import android.database.MatrixCursor
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import android.view.KeyEvent
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import com.google.common.util.concurrent.MoreExecutors
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarSong
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.widget.PlayerWidgetState
import dev.musicplayer.music_player.widget.PlayerWidgetUpdater
import dev.musicplayer.music_player.widget.WidgetActionReceiver
import dev.musicplayer.music_player.widget.WidgetStartToken
import java.io.File
import java.io.FileNotFoundException
import java.util.concurrent.AbstractExecutorService
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutionException
import java.util.concurrent.TimeUnit
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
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
import org.robolectric.shadows.AudioDeviceInfoBuilder
import org.robolectric.util.ReflectionHelpers

/** Play goes on with the queue from before Android ended the app. Songs 1 to 5 are [CarTestKit]'s. */
@OptIn(UnstableApi::class) // createTestOnlyControllerInfo
@RunWith(RobolectricTestRunner::class)
class SavedQueueTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val file by lazy { File(folder.root, "queue.json") }
    private val store by lazy { SavedQueueStore(file, MoreExecutors.newDirectExecutorService()) }
    private val player by lazy { ExoPlayer.Builder(context).build() }
    private val privateIds = mutableSetOf<Long>()
    private val keeper by lazy { SavedQueueKeeper(player, privateIds::contains, store::save) }
    private var service: ServiceController<PlaybackService>? = null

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
        forgetStores()
    }

    private fun forgetStores() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(PlayerWidgetUpdater::class.java, "shared", null)
    }

    private fun widgetState() =
        PlayerWidgetUpdater.inThisProcess(context).stateFor(CarLibraryStore.inThisProcess(context).current())

    private fun saved(): SavedQueue? = store.read { it }.get()

    private fun play(vararg songIds: Long, at: Int = 0, positionMs: Long = 0) {
        player.addListener(keeper)
        player.setMediaItems(songIds.map(::item), at, positionMs)
        mainLooper.idle()
    }

    private fun item(songId: Long) =
        MediaItem.Builder().setMediaId("$songId").setUri("content://media/$songId").build()

    private fun resumption(presentSongs: Set<Long>) =
        resumptionOn(CarTestKit.songs.filter { it.mediaStoreId in presentSongs })

    private fun resumptionOn(phone: List<CarSong>, library: CarLibrary = CarTestKit.library()) = QueueResumption(
        store,
        { library },
        { CarTestKit.songsOnPhone(phone) },
        { MediaItem.Builder().setMediaId("${it.id}").build() },
        MoreExecutors.directExecutor(),
    )

    private fun assertNothingToResume() {
        val resumed = resumption(presentSongs = setOf(101)).resume {}
        assertThrows(ExecutionException::class.java) { resumed.get() }
    }

    @Test
    fun theQueueItsPlaceAndTheRepeatModeAreSaved() {
        play(3, 1, 2, at = 1, positionMs = 61_000)
        assertEquals(SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_OFF), saved())

        player.repeatMode = Player.REPEAT_MODE_ALL
        player.seekTo(2, 5_000)
        mainLooper.idle()
        assertEquals(SavedQueue(listOf(3, 1, 2), 2, 5_000, Player.REPEAT_MODE_ALL), saved())
    }

    @Test
    fun aPrivateSongIsNeverSavedAndNothingIsWhileItPlays() {
        privateIds += -1
        play(1, -1, 2, at = 2, positionMs = 7_000)
        assertEquals(SavedQueue(listOf(1, 2), 1, 7_000, Player.REPEAT_MODE_OFF), saved())

        player.seekTo(1, 0)
        mainLooper.idle()
        assertNull(saved())
        assertFalse(file.exists())
    }

    @Test
    fun theSavedQueueGoesWithTheCard() {
        play(1, 2)
        keeper.onStoppedByController()
        player.stop()
        mainLooper.idle()
        assertNull("dismissed", saved())

        player.setMediaItem(item(3))
        player.prepare()
        mainLooper.idle()
        assertEquals("a song again", listOf(3L), saved()?.songIds)

        keeper.end(isSwipedAway = true)
        assertNull("service ended", saved())

        player.seekTo(0)
        mainLooper.idle()
        player.clearMediaItems()
        mainLooper.idle()
        assertNull("queue emptied", saved())
    }

    /** Tasks that run only when a test says so, as when the store's thread has not got to them. */
    private class HeldTasks : AbstractExecutorService() {
        private val tasks = ArrayDeque<Runnable>()

        fun runAll() {
            while (tasks.isNotEmpty()) tasks.removeFirst().run()
        }

        override fun execute(command: Runnable) {
            tasks += command
        }

        override fun shutdown() {}

        override fun shutdownNow(): MutableList<Runnable> = mutableListOf()

        override fun isShutdown() = false

        override fun isTerminated() = false

        override fun awaitTermination(timeout: Long, unit: TimeUnit) = true
    }

    @Test
    fun aForgottenQueueIsGoneBeforeTheServiceEnds() {
        // Android may end the app right after the card is swiped away, before the store's thread runs.
        val held = HeldTasks()
        val store = SavedQueueStore(file, MoreExecutors.listeningDecorator(held))
        val queue = SavedQueue(listOf(1, 2), 0, 0, Player.REPEAT_MODE_OFF)
        store.save(queue)
        held.runAll()
        assertTrue(file.exists())
        store.save(queue.copy(currentIndex = 1))
        store.save(null)
        assertFalse("forgotten at once", file.exists())
        held.runAll()
        assertFalse("the queue waiting to be written does not come back", file.exists())
        store.save(queue)
        held.runAll()
        assertTrue("saves go on", file.exists())
    }

    /** Android starts the ended service again by itself, and may end it while the card shows. */
    @Test
    fun aServiceThatHadNoQueueKeepsTheSavedOne() {
        val queue = SavedQueue(listOf(1), 0, 0, Player.REPEAT_MODE_OFF)
        store.save(queue)
        player.addListener(keeper)
        mainLooper.idle()
        keeper.end(isSwipedAway = true)
        assertEquals(queue, saved())
    }

    @Test
    fun songsThatAreGoneAreSkipped() {
        store.save(SavedQueue(listOf(1, 99, 2, 3, 4), 3, 61_000, Player.REPEAT_MODE_ALL))
        var repeatMode = -1
        val same = resumption(setOf(102, 103, 104)).resume { repeatMode = it }.get()
        assertEquals(listOf("2", "3", "4"), same.mediaItems.map { it.mediaId })
        assertEquals(1, same.startIndex)
        assertEquals(61_000, same.startPositionMs)
        assertEquals(Player.REPEAT_MODE_ALL, repeatMode)

        val next = resumption(setOf(101, 102, 104)).resume {}.get()
        assertEquals("the next song", "4", next.mediaItems[next.startIndex].mediaId)
        assertEquals("from its beginning", C.TIME_UNSET, next.startPositionMs)
    }

    /** Song 1's file got another id while the app was closed, and song 5's file got its old one. */
    @Test
    fun aSongWhoseIdIsAnotherFileNowCountsAsGone() {
        store.save(SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_OFF))
        val phone = CarTestKit.songs.map { song ->
            when (song.id) {
                1L -> song.copy(mediaStoreId = 901)
                5L -> song.copy(mediaStoreId = 101)
                else -> song
            }
        }
        val left = resumptionOn(phone).resume {}.get()
        assertEquals(listOf("3", "2"), left.mediaItems.map { it.mediaId })
        assertEquals("the next song", 1, left.startIndex)
        assertEquals("from its beginning", C.TIME_UNSET, left.startPositionMs)
    }

    @Test
    fun aLibraryListWithoutPathsStillBringsTheQueueBack() {
        store.save(SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_OFF))
        val old = CarLibrary.parse(CarTestKit.snapshotJson.replace(Regex(", \"path\": \"Music/.*?\\}"), "}"))
        assertNull(old.song(1)?.path)
        assertEquals(3, resumptionOn(CarTestKit.songs, old).resume {}.get().mediaItems.size)
    }

    @Test
    fun nothingLeftOrUnreadableGivesNoQueue() {
        assertNothingToResume()
        store.save(SavedQueue(listOf(2), 0, 0, Player.REPEAT_MODE_OFF))
        assertNothingToResume()
        val outside = """{"songIds":[1],"currentIndex":4,"positionMs":0,"repeatMode":0}"""
        for (damaged in listOf("", "{", "[]", outside)) {
            file.writeText(damaged)
            assertNothingToResume()
        }
    }

    private fun startServiceWithSavedQueue() {
        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
        PhoneSongs.songs = CarTestKit.songs
        Robolectric.buildContentProvider(PhoneSongs::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        SavedQueueStore.inThisProcess(context).run {
            save(SavedQueue(listOf(3, 1, 2), 1, 61_000, Player.REPEAT_MODE_ALL))
            read {}.get()
        }
        service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
    }

    /** As Android sends a button of the card. */
    private fun playKey() = key(KeyEvent.KEYCODE_MEDIA_PLAY)

    private fun key(keyCode: Int, action: Int = KeyEvent.ACTION_DOWN) = Intent(Intent.ACTION_MEDIA_BUTTON)
        .setClass(context, PlaybackService::class.java)
        .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(action, keyCode))

    private fun widgetPlay(token: String = WidgetStartToken.issue(), action: String = WidgetActionReceiver.ACTION_PLAY) =
        Intent(action).putExtra(WidgetActionReceiver.EXTRA_TOKEN, token)

    private fun pressPlay(intent: Intent = playKey()): Player {
        service!!.withIntent(intent).startCommand(0, 1)
        mainLooper.idle()
        // The queue is read on the store's thread and set on the main one.
        SavedQueueStore.inThisProcess(context).read {}.get()
        mainLooper.idle()
        return service!!.get().sessions.single().player
    }

    @Test
    fun playOnTheCardAfterAndroidEndedTheAppGoesOnWithTheQueue() {
        startServiceWithSavedQueue()
        assertTheQueueGoesOn(pressPlay())
    }

    @Test
    fun playOnAWidgetAfterAndroidEndedTheAppGoesOnWithTheQueue() {
        startServiceWithSavedQueue()
        assertTheQueueGoesOn(pressPlay(widgetPlay()))
        assertTheQueueGoesOn(pressPlay(widgetPlay())) // A second tap.
    }

    @Test
    fun theWidgetsShowTheSavedSongWithPlayAfterAndroidEndedTheApp() {
        startServiceWithSavedQueue()
        val state = widgetState() as PlayerWidgetState.Song
        assertEquals("Paper Lanterns" to "Mira Vale", state.title to state.artist)
        assertEquals(1L to 101L, state.songId to state.mediaStoreId)
        assertFalse(state.isPlaying)
        assertEquals("61 of 200 s", 305, state.progress)
        assertFalse(state.isFavourite)

        pressPlay(widgetPlay())
        assertTrue((widgetState() as PlayerWidgetState.Song).isPlaying)

        // The user swiped the app away: the queue is gone on purpose.
        SavedQueueRestoreLink.inThisProcess.isSwipedAway = true
        service!!.destroy()
        service = null
        assertEquals(PlayerWidgetState.NothingPlayed(CarTestKit.songs.size), widgetState())
    }

    @Test
    fun theWidgetsShowTheSongThatPlayWouldGoOnWith() {
        startServiceWithSavedQueue()
        PhoneSongs.songs = CarTestKit.songs.filter { it.id != 1L }
        val next = widgetState() as PlayerWidgetState.Song
        assertEquals("the current song is gone", "Ember Road", next.title)
        assertEquals("from its beginning", 0, next.progress)
        assertTrue("a Favourite in the last library list", next.isFavourite)

        PhoneSongs.songs = emptyList()
        assertEquals(PlayerWidgetState.NothingPlayed(CarTestKit.songs.size), widgetState())
    }

    @Test
    fun nextOnTheCardAfterAndroidEndedTheAppPlaysTheNextSongOfTheQueue() {
        startServiceWithSavedQueue()
        val player = pressPlay(key(KeyEvent.KEYCODE_MEDIA_NEXT))
        assertTheQueuePlaysFrom(player, index = 2)

        // A headset sends the key's release too, and the queue is there now.
        pressPlay(key(KeyEvent.KEYCODE_MEDIA_NEXT, KeyEvent.ACTION_UP))
        assertTheQueuePlaysFrom(player, index = 2)
    }

    @Test
    fun previousOnTheCardAfterAndroidEndedTheAppStartsTheSongAgain() {
        startServiceWithSavedQueue()
        // As always when more than 3 s of the song have played.
        assertTheQueuePlaysFrom(pressPlay(key(KeyEvent.KEYCODE_MEDIA_PREVIOUS)), index = 1)
    }

    @Test
    fun nextOnTheCardWithNothingSavedStartsNothing() {
        startServiceWithSavedQueue()
        SavedQueueStore.inThisProcess(context).save(null)
        service!!.withIntent(key(KeyEvent.KEYCODE_MEDIA_NEXT)).startCommand(0, 1)
        SavedQueueStore.inThisProcess(context).read {}.get()
        mainLooper.idle()
        assertEquals(0, service!!.get().sessionPlayer().mediaItemCount)
    }

    @Test
    fun nextAndPreviousOnAWidgetAfterAndroidEndedTheApp() {
        startServiceWithSavedQueue()
        val player = pressPlay(widgetPlay(action = WidgetActionReceiver.ACTION_NEXT))
        assertTheQueuePlaysFrom(player, index = 2)
        // A second quick tap, sent before the widget knew of the queue.
        pressPlay(widgetPlay(action = WidgetActionReceiver.ACTION_PREVIOUS))
        assertTheQueuePlaysFrom(player, index = 1)
    }

    @Test
    fun nextOnAWidgetWithNothingSavedShufflesAllSongs() {
        startServiceWithSavedQueue()
        SavedQueueStore.inThisProcess(context).save(null)
        // The words for an unknown artist are not there in these tests.
        val json = CarTestKit.snapshotJson.replace(Regex("\"artist\": *\"\""), "\"artist\":\"Nobody\"")
        CarLibraryStore.inThisProcess(context).save(json)
        val player = pressPlay(widgetPlay(action = WidgetActionReceiver.ACTION_NEXT))
        waitForQueue(player)
        assertEquals(CarTestKit.songs.size, player.mediaItemCount)
        assertTrue(player.playWhenReady)
    }

    /** The library is read on a thread of its own. */
    private fun waitForQueue(player: Player) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(5)
        while (player.mediaItemCount == 0 && System.nanoTime() < endAt) {
            Thread.sleep(5)
            mainLooper.idle()
        }
    }

    private fun assertTheQueuePlaysFrom(player: Player, index: Int) {
        assertEquals(3, player.mediaItemCount)
        assertEquals(index, player.currentMediaItemIndex)
        assertEquals(0, player.currentPosition)
        assertEquals(Player.REPEAT_MODE_ALL, player.repeatMode)
        assertTrue(player.playWhenReady)
    }

    @Test
    fun anotherAppCantPressPlayOnTheWidget() {
        startServiceWithSavedQueue()
        service!!.withIntent(widgetPlay(token = "guess")).startCommand(0, 1)
        SavedQueueStore.inThisProcess(context).read {}.get()
        mainLooper.idle()
        assertTrue(service!!.get().sessions.isEmpty())
    }

    private fun assertTheQueueGoesOn(player: Player) {
        val songIds = List(player.mediaItemCount) { player.getMediaItemAt(it).mediaId }
        assertEquals(listOf("3", "1", "2"), songIds)
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(61_000, player.currentPosition)
        assertEquals(Player.REPEAT_MODE_ALL, player.repeatMode)
        assertEquals("Paper Lanterns", player.mediaMetadata.title)
        assertTrue(player.playWhenReady)
    }

    /** The app opened after Android ended it: the queue comes back paused, ready for Play. */
    private fun restoreForApp(): Boolean {
        val restored = SavedQueueRestoreLink.inThisProcess.restorePaused()
        SavedQueueStore.inThisProcess(context).read {}.get()
        mainLooper.idle()
        return restored.get()
    }

    @Test
    fun theAppGetsTheSavedQueueBackPausedWithoutPlaying() {
        startServiceWithSavedQueue()
        assertTrue(restoreForApp())
        val player = service!!.get().sessionPlayer()
        val songIds = List(player.mediaItemCount) { player.getMediaItemAt(it).mediaId }
        assertEquals(listOf("3", "1", "2"), songIds)
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(61_000, player.currentPosition)
        assertEquals(Player.REPEAT_MODE_ALL, player.repeatMode)
        assertFalse("never starts the sound", player.playWhenReady)
        assertFalse("a queue is there already", restoreForApp())
    }

    /**
     * Left with Back when nothing was played, or stopped by Android: it stops the service of music that has
     * been paused for a while once the app's screen is gone.
     */
    @Test
    fun theQueueThatCameBackIsStillThereWhenTheServiceEndsAndStartsAgain() {
        startServiceWithSavedQueue()
        assertTrue(restoreForApp())
        service!!.destroy()

        service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
        assertTrue(restoreForApp())
        val player = service!!.get().sessionPlayer()
        assertEquals(3, player.mediaItemCount)
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(61_000, player.currentPosition)

        // Closed for good this time.
        service!!.get().onTaskRemoved(null)
        service!!.destroy()
        service = null
        assertNull(SavedQueueStore.inThisProcess(context).read { it }.get())
    }

    @Test
    fun aSwipeInRecentAppsForgetsTheQueueThatCameBack() {
        startServiceWithSavedQueue()
        assertTrue(restoreForApp())
        service!!.get().onTaskRemoved(null)
        service!!.destroy()
        service = null
        assertNull(SavedQueueStore.inThisProcess(context).read { it }.get())
    }

    /** Every file got a new id while the app was closed; the app's first scan finds the songs again. */
    @Test
    fun theAppGetsTheQueueBackAfterItSentTheNewIds() {
        startServiceWithSavedQueue()
        PhoneSongs.songs = CarTestKit.songs.map { it.copy(mediaStoreId = it.mediaStoreId + 800) }
        assertFalse("not found yet", restoreForApp())

        CarLibraryStore.inThisProcess(context)
            .save(CarTestKit.snapshotJson.replace("\"mediaStoreId\": 10", "\"mediaStoreId\": 90"))
        mainLooper.idle()

        assertTrue(restoreForApp())
        val player = service!!.get().sessionPlayer()
        val files = List(player.mediaItemCount) { player.getMediaItemAt(it).localConfiguration!!.uri.lastPathSegment }
        assertEquals(listOf("903", "901", "902"), files)
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(61_000, player.currentPosition)
        assertFalse(player.playWhenReady)
        // Other tests in this process expect the usual ids.
        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
    }

    @Test
    fun theAppGetsNothingBackWithNoSavedQueueOrNoService() {
        assertFalse("no service", restoreForApp())
        startServiceWithSavedQueue()
        SavedQueueStore.inThisProcess(context).run {
            save(null)
            read {}.get()
        }
        assertFalse("nothing saved", restoreForApp())
        assertEquals(0, service!!.get().sessionPlayer().mediaItemCount)
        service!!.destroy()
        service = null
        assertFalse("the service ended", restoreForApp())
    }

    private fun PlaybackService.sessionPlayer(): Player =
        ReflectionHelpers.getField<MediaSession>(this, "session").player

    /** Android's Bluetooth starts the service when a car connects; the car may send a play key. */
    @Test
    @Config(sdk = [34])
    fun aBluetoothDeviceThatMayJustHaveConnectedDoesNotStartTheMusic() {
        val audio = context.getSystemService(AudioManager::class.java)
        val headset =
            AudioDeviceInfoBuilder.newBuilder().setType(AudioDeviceInfo.TYPE_BLUETOOTH_A2DP).build()
        // The builder leaves out that it plays sound.
        val port = ReflectionHelpers.getField<Any>(headset, "mPort")
        ReflectionHelpers.setField(port, "mRole", AUDIO_PORT_ROLE_SINK)
        var nowMs = 0L
        var isAutoPlayOn = false
        val handler = Handler(Looper.getMainLooper())
        val guard = BluetoothResumeGuard(audio, { nowMs }, handler, { isAutoPlayOn }, onAutoPlay = {})
        shadowOf(audio).addOutputDevice(headset, /* notifyAudioDeviceCallbacks= */ false)
        guard.start()
        mainLooper.idle()
        val car = CarTestKit.session(CarTestKit.store())
        val callback = PlaybackSessionCallback(guard, { null }, car, isRealCarApp = { _, _, _ -> true }) {}
        val session = MediaSession.Builder(context, player).build()
        val sender = MediaSession.ControllerInfo
            .createTestOnlyControllerInfo("com.example", 1, 1, 0, 0, false, Bundle.EMPTY, true)
        fun isIgnored(intent: Intent) = callback.onMediaButtonEvent(session, sender, intent)

        assertTrue("a key of the headset", isIgnored(playKey().setComponent(null)))
        val keyUpToAndroid11 = playKey().putExtra(Intent.EXTRA_PACKAGE_NAME, "com.android.bluetooth")
        assertTrue("up to Android 11", isIgnored(keyUpToAndroid11))
        assertFalse("the card", isIgnored(playKey()))
        isAutoPlayOn = true
        assertFalse("auto-play is on", isIgnored(playKey().setComponent(null)))
        isAutoPlayOn = false
        nowMs = BluetoothResumeRule.AUTO_PLAY_WINDOW_MS + 1
        assertFalse("pressed later", isIgnored(playKey().setComponent(null)))
        session.release()
        guard.stop()
    }

    private companion object {
        /** android.media.AudioPort.ROLE_SINK, which is hidden. */
        const val AUDIO_PORT_ROLE_SINK = 2
    }
}
