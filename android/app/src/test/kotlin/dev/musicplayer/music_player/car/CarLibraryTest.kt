package dev.musicplayer.music_player.car

import dev.musicplayer.music_player.playback.KnownSongs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.nio.file.Files

/** org.json is part of Android, so these run under Robolectric. */
@RunWith(RobolectricTestRunner::class)
class CarLibraryTest {
    @Test
    fun snapshotJsonReadsAsTheSameLibrary() {
        val parsed = CarLibrary.parse(CarTestKit.snapshotJson)
        val expected = CarTestKit.library()

        assertEquals(expected.songs, parsed.songs)
        assertEquals(expected.playlists, parsed.playlists)
        assertEquals(expected.smartPlaylists, parsed.smartPlaylists)
        assertEquals(expected.mixes, parsed.mixes)
        assertEquals(expected.folders, parsed.folders)
        assertEquals(expected.artists, parsed.artists)
        assertEquals(expected.recentSongIds, parsed.recentSongIds)
        assertEquals(expected.favouriteSongIds, parsed.favouriteSongIds)
        assertEquals(expected.playRule, parsed.playRule)
        assertTrue(parsed.isAiOn && parsed.isFromApp)
    }

    @Test
    fun aSnapshotSavedBeforeSmartPlaylistsStillReads() {
        val line = "  \"smartPlaylists\": [{\"id\": 4, \"name\": \"Calm evenings\", \"songIds\": [5, 3]}],\n"
        assertTrue(CarTestKit.snapshotJson.contains(line))

        val parsed = CarLibrary.parse(CarTestKit.snapshotJson.replace(line, ""))

        assertEquals(emptyList<CarPlaylist>(), parsed.smartPlaylists)
        assertEquals(CarTestKit.library().playlists, parsed.playlists)
    }

    @Test(expected = IllegalArgumentException::class)
    fun aSnapshotOfAnotherVersionIsRefused() {
        assertTrue(CarTestKit.snapshotJson.contains("\"version\": 1"))
        CarLibrary.parse(CarTestKit.snapshotJson.replace("\"version\": 1", "\"version\": 2"))
    }

    @Test(expected = IllegalArgumentException::class)
    fun aSnapshotWithAMissingListIsRefused() {
        assertTrue(CarTestKit.snapshotJson.contains("\"favouriteSongIds\": [2],"))
        CarLibrary.parse(CarTestKit.snapshotJson.replace("\"favouriteSongIds\": [2],", ""))
    }

    @Test
    fun savedSnapshotSurvivesARestartAndItsSongsMayPlay() {
        val knownSongs = KnownSongs()
        val file = File(Files.createTempDirectory("car").toFile(), "car_library.json")
        val store = CarLibraryStore(file, knownSongs)
        var changes = 0
        store.addListener { changes++ }

        store.save(CarTestKit.snapshotJson)

        assertEquals(1, changes)
        assertEquals(103L, knownSongs.mediaStoreIdOf(3))
        val reopened = CarLibraryStore(file, KnownSongs())
        assertEquals(5, reopened.current().songs.size)
    }

    @Test
    fun aSmartPlaylistSentWithoutSongsKeepsItsLastListAlsoAfterARestart() {
        val file = File(Files.createTempDirectory("car").toFile(), "car_library.json")
        CarLibraryStore(file, KnownSongs()).save(CarTestKit.snapshotJson)
        val sent = "[{\"id\": 4, \"name\": \"Calm evenings\", \"songIds\": [5, 3]}]"
        val withoutSongs = "[{\"id\": 4, \"name\": \"Calm nights\"}, {\"id\": 6, \"name\": \"New\"}]"
        assertTrue(CarTestKit.snapshotJson.contains(sent))
        val snapshot = CarTestKit.snapshotJson
            .replace(sent, withoutSongs)
            .replace("\"favouriteSongIds\": [2]", "\"favouriteSongIds\": [1]")

        // Each store reads the file again, as after a restart.
        repeat(2) { CarLibraryStore(file, KnownSongs()).save(snapshot) }

        val kept = CarLibraryStore(file, KnownSongs()).current()
        assertEquals(listOf(CarPlaylist(4, "Calm nights", listOf(5, 3))), kept.smartPlaylists)
        assertEquals(listOf(1L), kept.favouriteSongIds)
    }

    @Test
    fun aBadSnapshotKeepsTheOldOne() {
        val store = CarTestKit.store()
        store.save(CarTestKit.snapshotJson)

        val result = runCatching { store.save("{\"version\":1}") }

        assertTrue(result.exceptionOrNull() is IllegalArgumentException)
        assertEquals(5, store.current().songs.size)
    }

    @Test
    fun withNoSnapshotTheCarKnowsTheAppHasNotSentOne() {
        val library = CarTestKit.store().current()

        assertFalse(library.isFromApp)
        assertTrue(library.songs.isEmpty())
    }

    @Test
    fun carIdsRoundTripAndPlainSongIdsAreNotCarIds() {
        val ids = listOf(
            CarMediaId.Root, CarMediaId.RecentTab, CarMediaId.ShuffleAll, CarMediaId.Playlist(12),
            CarMix("Calm: A@B", emptyList(), id = 0).mediaId, CarMix("Calm", emptyList()).mediaId,
            CarFolder("Music", "A:B/C@D", emptyList()).mediaId, CarArtist("", emptyList()).mediaId,
            CarMediaId.Song(CarArtist("@A:B@1", emptyList()).mediaId, 7, 42), CarMediaId.Song(CarMediaId.SearchResults, 0, 5),
        )
        ids.forEach { assertEquals(it, CarMediaId.parse(it.text)) }
        assertNull(CarMediaId.parse("123"))
        assertNull(CarMediaId.parse("song:x@1@recent"))
        assertNull(CarMediaId.parse("song:1@1@shuffle-all"))
    }

    /** Media3 cuts a car's list off above a fixed size, and each song row carries its list's id. */
    @Test
    fun aVeryLongNameKeepsRowIdsShort() {
        val names = listOf("a".repeat(5_000), "a".repeat(5_001))
        val ids = names.map { CarMediaId.Song(CarArtist(it, emptyList()).mediaId, 0, 1).text }
        assertTrue(ids[0].length < 40)
        assertNotEquals(ids[0], ids[1])
    }

    private fun snapshotOf(songCount: Int): String {
        val songs = (1..songCount).joinToString(",") {
            """{"id":$it,"mediaStoreId":${100_000 + it},"title":"Song number $it","artist":"Artist ${it % 300}",""" +
                """"album":"Album ${it % 500}","durationMs":200000,"path":"Music/Album ${it % 500}/Song number $it.mp3","modifiedSec":1700000000}"""
        }
        val ids = (1..songCount).joinToString(",")
        return """{"version":1,"playRule":{"countMinSeconds":30,"countMinPercent":50},"recentLimit":100,"isAiOn":true,
            "songs":[$songs],"recentSongIds":[1,2],"favouriteSongIds":[$ids],"playlists":[{"id":1,"name":"All","songIds":[$ids]}],
            "smartPlaylists":[],"mixes":[],"folders":[],"artists":[]}"""
    }

    /** What this thread allocates in [work], the smallest of a few rounds. By reflection: Android has no such class. */
    private fun allocatedBytes(work: () -> Unit): Long {
        val threads = Class.forName("java.lang.management.ManagementFactory").getMethod("getThreadMXBean").invoke(null)
        val allocated = Class.forName("com.sun.management.ThreadMXBean").getMethod("getThreadAllocatedBytes", Long::class.javaPrimitiveType)
        @Suppress("DEPRECATION")
        fun now() = allocated.invoke(threads, Thread.currentThread().id) as Long
        return (1..5).minOf {
            val before = now()
            work()
            now() - before
        }
    }

    @Test
    fun savingReadsTheSnapshotOnlyOnce() {
        val folder = Files.createTempDirectory("car").toFile()
        val json = snapshotOf(songCount = 5_000)
        val store = CarLibraryStore(File(folder, "car_library.json"), KnownSongs())
        store.save(json)
        val parseBytes = allocatedBytes { CarLibrary.parse(json) }
        val saveBytes = allocatedBytes { store.save(json) }
        folder.deleteRecursively()
        // Read once it is 1.05 times one parse, read twice 1.95 times.
        assertTrue("$saveBytes bytes for a save, $parseBytes for one parse", saveBytes < parseBytes * 1.5)
    }
}
