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
import org.junit.Assert.assertNotEquals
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
        load(list)
    }

    private fun load(list: CarMediaId) = done(browser.getChildren(list.text, 0, 100, null)).value!!

    /** The pages the car is told to load again when the app sends [snapshotJson]; it loads them. */
    private fun reloadedAfter(snapshotJson: String, meanwhile: () -> Unit = {}): Set<String> {
        repeat(5) { settle() }
        reloaded.clear()
        store.save(snapshotJson)
        meanwhile()
        repeat(5) { settle() }
        return reloaded.toSet().onEach { load(requireNotNull(CarMediaId.parse(it))) }
    }

    private fun changed(vararg changes: Pair<String, String>) = changes.fold(CarTestKit.snapshotJson) { json, (old, new) ->
        json.replace(old, new).also { assertNotEquals(old, json, it) }
    }

    private val artist = CarTestKit.library().artists[0].mediaId
    private val folder = CarTestKit.library().folders[0].mediaId
    private val played = "\"recentSongIds\": [3, 1]" to "\"recentSongIds\": [1, 3]"

    @Test
    fun aPlayedSongReloadsOnlyRecentlyPlayed() {
        listOf(
            CarMediaId.Root, CarMediaId.RecentTab, CarMediaId.PlaylistsTab, CarMediaId.LibraryTab, CarMediaId.Artists,
            CarMediaId.Favourites, artist, folder,
        ).forEach(::open)
        assertEquals(setOf(CarMediaId.RecentTab.text), reloadedAfter(changed(played)))
        assertEquals("nothing new", emptySet<String>(), reloadedAfter(changed(played)))
        assertEquals("back as it was", setOf(CarMediaId.RecentTab.text), reloadedAfter(CarTestKit.snapshotJson))
    }

    @Test
    fun aNewOrRenamedSongReloadsEveryOpenPageThatShowsIt() {
        listOf(CarMediaId.RecentTab, CarMediaId.Playlist(9), CarMediaId.SmartPlaylist(4), CarMediaId.Artists, artist, folder)
            .forEach(::open)
        val newSong = "\"Mira Vale\", \"songIds\": [2, 1]" to "\"Mira Vale\", \"songIds\": [2, 1, 4]"
        assertEquals(setOf(CarMediaId.Artists.text, artist.text), reloadedAfter(changed(newSong)))
        val renamed = "\"Paper Lanterns\"" to "\"Paper Lamps\""
        assertEquals(
            setOf(CarMediaId.RecentTab.text, "playlist:9", artist.text, folder.text),
            reloadedAfter(changed(newSong, renamed)),
        )
        done(browser.unsubscribe(artist.text))
        assertEquals(setOf(CarMediaId.Artists.text), reloadedAfter(changed(renamed)))
    }

    /** The first page came from the old library, and the second from the new one. */
    @Test
    fun aLibraryThatArrivesWhileTheCarLoadsAListReloadsIt() {
        open(CarMediaId.RecentTab)
        val carLibrary = ReflectionHelpers.getField<CarLibrarySession>(service.get(), "carLibrary")
        val reloaded = reloadedAfter(changed(played)) { carLibrary.onGetChildren(CarMediaId.RecentTab.text, 1, 1).get() }
        assertEquals(setOf(CarMediaId.RecentTab.text), reloaded)
    }

    @Test
    fun aListThatIsGoneIsToldOnce() {
        open(CarMediaId.Playlist(9))
        val gone = changed("{\"id\": 9, \"name\": \"Road trip\", \"songIds\": [2, 3, 2, 1]}" to "")
        repeat(2) { time ->
            this.reloaded.clear()
            store.save(gone)
            repeat(5) { settle() }
            assertEquals(if (time == 0) listOf("playlist:9") else emptyList(), reloaded)
        }
    }
}
