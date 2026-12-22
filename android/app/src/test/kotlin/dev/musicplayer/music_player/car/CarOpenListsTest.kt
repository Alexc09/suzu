package dev.musicplayer.music_player.car

import android.content.Context
import android.os.Looper
import androidx.media3.session.LibraryResult
import androidx.media3.session.MediaBrowser
import androidx.media3.session.MediaLibraryService.LibraryParams
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.playback.PlaybackService
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.util.ReflectionHelpers
import java.util.concurrent.Future

/** A real browser with pages of the car's menu open, on the real service. */
@RunWith(RobolectricTestRunner::class)
class CarOpenListsTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private lateinit var store: CarLibraryStore
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var browser: MediaBrowser
    private val reloaded = mutableListOf<String>()

    @Before
    fun setUp() {
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        store = CarLibraryStore.inThisProcess(context)
        store.save(CarTestKit.snapshotJson)
        service = Robolectric.buildService(PlaybackService::class.java).create()
        // These tests run without the app's resources.
        val carLibrary = ReflectionHelpers.getField<CarLibrarySession>(service.get(), "carLibrary")
        ReflectionHelpers.setField(carLibrary, "words", FakeCarWords)
        val session = ReflectionHelpers.getField<MediaSession>(service.get(), "session")
        browser = done(
            MediaBrowser.Builder(context, session.token).setListener(object : MediaBrowser.Listener {
                override fun onChildrenChanged(browser: MediaBrowser, parentId: String, itemCount: Int, params: LibraryParams?) {
                    reloaded += parentId
                }
            }).buildAsync(),
        )
    }

    @After
    fun tearDown() {
        browser.release()
        service.destroy()
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
    }

    private fun <T> done(future: Future<T>): T {
        repeat(200) {
            if (future.isDone) return future.get()
            settle()
        }
        error("Not done")
    }

    /** The service reads the library on its own thread. */
    private fun settle() {
        shadowOf(Looper.getMainLooper()).idle()
        Thread.sleep(5)
    }

    private fun open(list: CarMediaId) {
        assertEquals(list.text, LibraryResult.RESULT_SUCCESS, done(browser.subscribe(list.text, null)).resultCode)
    }

    private fun reloadedAfterAChange(): Set<String> {
        repeat(5) { settle() }
        reloaded.clear()
        store.save(CarTestKit.snapshotJson)
        repeat(5) { settle() }
        return reloaded.toSet()
    }

    @Test
    fun everyOpenPageIsLoadedAgainWhenTheLibraryChanges() {
        val library = CarTestKit.library()
        val pages = listOf(
            CarMediaId.RecentTab, CarMediaId.MixesTab, CarMediaId.Playlist(9), CarMediaId.SmartPlaylist(4),
            library.folders[0].mediaId, library.artists[0].mediaId,
        )
        pages.forEach(::open)
        assertEquals(pages.map { it.text }.toSet(), reloadedAfterAChange())

        done(browser.unsubscribe(library.artists[0].mediaId.text))
        assertEquals(pages.dropLast(1).map { it.text }.toSet(), reloadedAfterAChange())
    }
}
