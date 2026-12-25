package dev.musicplayer.music_player.playback

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.ContextWrapper
import android.content.Intent
import android.content.pm.ProviderInfo
import android.content.res.Resources
import android.database.Cursor
import android.net.Uri
import android.os.Looper
import android.provider.MediaStore
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.widget.PlayerWidgetIntents
import dev.musicplayer.music_player.widget.WidgetStartToken
import dev.musicplayer.music_player.widget.WidgetActionReceiver
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.util.ReflectionHelpers
import java.time.Duration
import java.util.concurrent.CopyOnWriteArrayList

/** Every start of the playback service calls startForeground in time, or Android ends the app. */
@RunWith(RobolectricTestRunner::class)
class ForegroundPromiseTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private lateinit var service: ServiceController<PlaybackService>

    @Before
    fun setUp() {
        forgetStores()
        service = Robolectric.buildService(PlaybackService::class.java)
        ReflectionHelpers.setField(ContextWrapper::class.java, service.get(), "mBase", WithWords(service.get().baseContext))
        service.create()
    }

    @After
    fun tearDown() {
        service.destroy()
        forgetStores()
    }

    /** The stores are one per process, so their songs would also be there in the next test class. */
    private fun forgetStores() {
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
    }

    @Test
    fun aPlayKeyWithAnEmptyQueueKeepsThePromise() =
        assertKept(PlayerWidgetIntents.mediaButton(context, android.view.KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE))

    @Test
    fun shuffleAllWithNoSongsKeepsThePromise() =
        assertKept(shuffleAll(WidgetStartToken.issue()))

    @Test
    fun shuffleAllWithAWrongTokenKeepsThePromise() =
        assertKept(shuffleAll("guess"))

    @Test
    fun theAppClosedRightAfterAStartKeepsThePromiseAtOnce() {
        start(shuffleAll("guess"))
        service.get().onTaskRemoved(null)
        assertEquals(ForegroundPromise.NOTIFICATION_ID, shadowOf(service.get()).lastForegroundNotificationId)
    }

    /**
     * Media3 knew no session then: the music played without its notification, and the service never
     * came to the foreground. (The notification itself needs the app's pictures, not here.)
     */
    @Test
    fun shuffleAllWithTheAppGonePlaysInASessionMedia3Knows() =
        assertAllSongsPlay(shuffleAll(WidgetStartToken.issue()))

    @Test
    fun playOnAWidgetWithNoSavedQueueStartsShuffleAll() =
        assertAllSongsPlay(shuffleAll(WidgetStartToken.issue()).setAction(WidgetActionReceiver.ACTION_PLAY))

    /** The user took the music permission back: reading the songs throws, which must not end the app. */
    @Test
    fun aWidgetTapWithoutTheMusicPermissionKeepsThePromise() {
        val failures = CopyOnWriteArrayList<Throwable>()
        val before = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { _, e -> failures += e }
        try {
            Robolectric.buildContentProvider(NoPermission::class.java)
                .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
            CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
            // Play finds no saved queue and goes on with Shuffle all.
            assertKept(shuffleAll(WidgetStartToken.issue()).setAction(WidgetActionReceiver.ACTION_PLAY))
        } finally {
            Thread.setDefaultUncaughtExceptionHandler(before)
        }
        assertEquals(emptyList<Throwable>(), failures)
    }

    private fun assertAllSongsPlay(intent: Intent) {
        PhoneSongs.songs = CarTestKit.songs
        Robolectric.buildContentProvider(PhoneSongs::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
        start(intent)

        val session = service.get().sessions.single()
        assertTrue(session.player.playWhenReady)
        assertEquals(CarTestKit.library().songs.size, session.player.mediaItemCount)
        assertNotNull("Media3's notification follows it", session.mediaNotificationControllerInfo)
    }

    private fun shuffleAll(token: String) = Intent(WidgetActionReceiver.ACTION_SHUFFLE_ALL)
        .putExtra(WidgetActionReceiver.EXTRA_TOKEN, token)

    private fun start(intent: Intent) {
        service.withIntent(intent).startCommand(0, 1)
        if (intent.getStringExtra(WidgetActionReceiver.EXTRA_TOKEN) == null) return
        // The songs are read on another thread.
        repeat(20) {
            Thread.sleep(10)
            shadowOf(Looper.getMainLooper()).idle()
        }
    }

    private fun assertKept(intent: Intent) {
        start(intent)
        assertEquals("not before the music had its time", 0, shadowOf(service.get()).lastForegroundNotificationId)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(ForegroundPromise.WAIT_FOR_MUSIC_MS))
        assertEquals(ForegroundPromise.NOTIFICATION_ID, shadowOf(service.get()).lastForegroundNotificationId)
        assertTrue("left again", shadowOf(service.get()).isForegroundStopped)
    }
}

private class NoPermission : ContentProvider() {
    override fun onCreate() = true
    override fun query(uri: Uri, columns: Array<String>?, where: String?, args: Array<String>?, order: String?): Cursor? =
        throw SecurityException("requires android.permission.READ_EXTERNAL_STORAGE")
    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, where: String?, args: Array<String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, where: String?, args: Array<String>?) = 0
}

/** These tests run without the app's resources: every text is the same. */
internal class WithWords(base: Context) : ContextWrapper(base) {
    @Suppress("DEPRECATION") // The public way to make a Resources.
    private val words = object : Resources(base.assets, base.resources.displayMetrics, base.resources.configuration) {
        override fun getText(id: Int): CharSequence = "Text"
    }

    override fun getResources(): Resources = words
}
