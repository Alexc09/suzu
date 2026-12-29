package dev.musicplayer.music_player.lyrics

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SongFileLocationTest {
    @Test
    fun phoneStoragePathsGiveThePrimaryVolume() {
        assertEquals(
            SongFileLocation("primary", "Music/Made Up Folder", "song one.mp3"),
            SongFileLocation.fromPath("/storage/emulated/0/Music/Made Up Folder/song one.mp3"),
        )
        assertEquals(
            SongFileLocation("primary", "", "root.flac"),
            SongFileLocation.fromPath("/storage/emulated/10/root.flac"),
        )
    }

    @Test
    fun sdCardPathsGiveTheirVolume() {
        assertEquals(
            SongFileLocation("1A2B-3C4D", "Music", "a.m4a"),
            SongFileLocation.fromPath("/storage/1A2B-3C4D/Music/a.m4a"),
        )
    }

    @Test
    fun pathsOutsideSharedStorageHaveNoLocation() {
        assertNull(SongFileLocation.fromPath("/data/user/0/app/a.mp3"))
        assertNull(SongFileLocation.fromPath("/storage/emulated/a.mp3"))
        assertNull(SongFileLocation.fromPath("/storage/emulated/0/Music/"))
    }

    @Test
    fun lrcNameHasTheSameBaseAndAnyCaseEnding() {
        val song = SongFileLocation("primary", "Music", "Made Up.Song.mp3")
        assertTrue(song.isLrcFileName("Made Up.Song.lrc"))
        assertTrue(song.isLrcFileName("Made Up.Song.LRC"))
        assertFalse(song.isLrcFileName("Made Up.Song.mp3.lrc"))
        assertFalse(song.isLrcFileName("Made Up.lrc"))
        assertFalse(song.isLrcFileName("Made Up.Song.txt"))
        assertTrue(SongFileLocation("primary", "", "noext").isLrcFileName("noext.lrc"))
    }

    @Test
    fun folderDocumentIdInsideCoveringTrees() {
        val song = SongFileLocation("primary", "Music/Made Up/Sub", "a.mp3")
        assertEquals("primary:Music/Made Up/Sub", song.folderDocumentIdIn("primary:Music"))
        assertEquals("primary:Music/Made Up/Sub", song.folderDocumentIdIn("primary:Music/Made Up/Sub"))
        assertEquals("primary:Music/Made Up/Sub", song.folderDocumentIdIn("primary:"))
        // Phone storage ignores case; the tree keeps its own spelling.
        assertEquals("primary:music/Made Up/Sub", song.folderDocumentIdIn("primary:music"))
    }

    @Test
    fun folderDocumentIdIsNullForTreesThatDoNotCoverTheSong() {
        val song = SongFileLocation("primary", "Music/Made Up", "a.mp3")
        assertNull(song.folderDocumentIdIn("primary:Music/Made"))
        assertNull(song.folderDocumentIdIn("primary:Music/Made Up/Sub"))
        assertNull(song.folderDocumentIdIn("1A2B-3C4D:Music"))
        assertNull(song.folderDocumentIdIn("msf:42"))
        assertNull(song.folderDocumentIdIn("no-separator"))
    }

    @Test
    fun theNameOfNewLyricsReplacesOnlyTheLastEnding() {
        for ((song, lyrics) in listOf("a.mp3" to "a.lrc", "a.mp4.m4a" to "a.mp4.lrc", "Song (2).mp3" to "Song (2).lrc", "noext" to "noext.lrc")) {
            val location = SongFileLocation("primary", "Music", song)
            assertEquals(lyrics, location.lrcFileName)
            assertTrue(location.isLrcFileName(lyrics))
        }
    }
}
