package dev.musicplayer.music_player.car

import android.os.Bundle
import android.provider.MediaStore
import androidx.media3.common.MediaItem
import dev.musicplayer.music_player.extras.QueueList
import dev.musicplayer.music_player.extras.QueueReplacements
import dev.musicplayer.music_player.playback.CoverVersions
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** The car replaces the queue inside the service, so the app must be told which list plays (extras/QueueReplacements). */
@RunWith(RobolectricTestRunner::class)
class CarQueueReportTest {
    private val replacements = QueueReplacements()
    private val session = CarTestKit.store().also { it.save(CarTestKit.snapshotJson) }
        .let { CarTestKit.session(it, replacements = replacements) }

    private fun row(mediaId: String) = MediaItem.Builder().setMediaId(mediaId).build()

    private fun voice(query: String, vararg extras: Pair<String, String>): MediaItem {
        val bundle = Bundle().apply { extras.forEach { (key, value) -> putString(key, value) } }
        val request = MediaItem.RequestMetadata.Builder().setSearchQuery(query).setExtras(bundle).build()
        return MediaItem.Builder().setMediaId("").setRequestMetadata(request).build()
    }

    /** Plays [item] and checks that the app hears [list] with the songs the player got. */
    private fun assertReported(list: QueueList?, item: MediaItem) {
        val queue = session.queueFor(listOf(item))!!.get()
        val change = requireNotNull(replacements.take())
        assertEquals(list, change.list)
        assertEquals(queue.mediaItems.map { it.mediaId.toLong() }, change.songIds)
        val source = if (list == null) QueueReplacements.CAR_SHUFFLE_ALL else QueueReplacements.CAR_LIST
        assertEquals(source, change.source)
    }

    @Test
    fun shuffleAllIsTheWholeLibrary() {
        assertReported(null, row("shuffle-all"))
        assertReported(null, voice(""))
    }

    @Test
    fun aListIsNamedAsInTheApp() {
        assertReported(QueueList("playlist", "Road trip", 9), row("playlist:9"))
        assertReported(QueueList("smartPlaylist", "Calm evenings", 4), row("smart:4"))
        val library = CarTestKit.library()
        assertReported(QueueList("mix", "Calm", 6), row(library.mixes[0].mediaId.text))
        assertReported(QueueList("folder", "Anime/OST"), row(library.folders[0].mediaId.text))
        assertReported(QueueList("folder", ""), row(library.folders[1].mediaId.text))
        assertReported(QueueList("artist", "Mira Vale"), row(library.artists[0].mediaId.text))
        assertReported(QueueList("artist", ""), row(library.artists[3].mediaId.text))
        assertReported(QueueList("favourites"), row("favourites"))
        assertReported(QueueList("recentlyPlayed"), row("recent"))
    }

    @Test
    fun aSongRowPlaysItsList() {
        assertReported(QueueList("playlist", "Road trip", 9), row("song:3@1@playlist:9"))
        assertReported(QueueList("recentlyPlayed"), row("song:1@1@recent"))
    }

    @Test
    fun aSongThatPlaysOnItsOwn() {
        assertReported(QueueList("search"), row("song:3@0@search"))
        assertReported(QueueList("other", "Glass Harbour"), row("song:3@0@playlist:77"))
        assertReported(QueueList("other", "Glass Harbour"), row("song:3@0@artist:0"))
    }

    @Test
    fun aVoiceRequestIsTheListItFound() {
        assertReported(QueueList("playlist", "Road trip", 9), voice("road trip"))
        assertReported(QueueList("artist", "Mira Vale"), voice("songs by Mira", MediaStore.EXTRA_MEDIA_ARTIST to "Mira Vale"))
        assertReported(QueueList("favourites"), voice("favourites"))
        assertReported(QueueList("search", "glass harbour"), voice("glass harbour"))
    }

    @Test
    fun nothingFoundTellsTheAppNothing() {
        assertThrows(Exception::class.java) { session.queueFor(listOf(voice("no such song")))!!.get() }
        assertNull(replacements.take())
    }

    @Test
    fun aMixFromASnapshotSavedBeforeAnUpdateHasItsTitleOnly() {
        val old = CarTestKit.library(mixes = listOf(CarMix("Calm · Ember Road", listOf(2))))
        assertEquals(QueueList("mix", "Calm · Ember Road"), CarTestKit.tree(old).queueListOf(old.mixes[0].mediaId))
    }

    /** Song 1's old id is another file's now, so it would play another song under its name. */
    @Test
    fun aSongThatIsNotAtItsOldAddressIsLeftOut() {
        val phone = CarTestKit.songsOnPhone(CarTestKit.songs.map { if (it.id == 1L) it.copy(path = "Music/other.mp3") else it })
        val session = CarTestKit.session(CarTestKit.store().apply { save(CarTestKit.snapshotJson) }, onPhone = phone)
        // Recently played: 3, then 1.
        val queue = session.queueFor(listOf(row("song:1@1@recent")))!!.get()
        assertEquals(listOf("3"), queue.mediaItems.map { it.mediaId })
        assertEquals(0, queue.startIndex)
        val road = session.queueFor(listOf(row("song:3@1@playlist:9")))!!.get()
        assertEquals("playlist 2, 3, 2, 1", listOf("2", "3", "2"), road.mediaItems.map { it.mediaId })
        assertEquals(1, road.startIndex)
    }

    @Test
    fun aChangedCoverHasAnotherAddressInTheCar() {
        val before = CarArtwork.uriOf("suzu.carartwork", 7_103)
        CoverVersions.inThisProcess.onTagsSaved(7_103)
        val after = CarArtwork.uriOf("suzu.carartwork", 7_103)
        assertNotEquals(before, after)
        assertEquals(listOf(7_103L, 7_103L), listOf(before, after).map(CarArtwork::mediaStoreIdOf))
    }
}
