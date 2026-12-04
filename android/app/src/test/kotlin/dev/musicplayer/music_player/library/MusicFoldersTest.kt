package dev.musicplayer.music_player.library

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MusicFoldersTest {
    private val root = "/storage/emulated/0"

    @Test
    fun songDirectlyInPickedFolderIsIncluded() {
        assertTrue(MusicFolders.isInPickedFolders("$root/Music/K-Pop/a.mp3", listOf("$root/Music/K-Pop")))
    }

    @Test
    fun songInSubfolderOfPickedFolderIsIncluded() {
        assertTrue(MusicFolders.isInPickedFolders("$root/Music/K-Pop/Live/a.mp3", listOf("$root/Music/K-Pop/")))
    }

    @Test
    fun folderWithSamePrefixIsNotIncluded() {
        assertFalse(MusicFolders.isInPickedFolders("$root/Music/K-Pop Remixes/a.mp3", listOf("$root/Music/K-Pop")))
    }

    @Test
    fun noPickedFoldersMeansNoSongs() {
        assertFalse(MusicFolders.isInPickedFolders("$root/Music/a.mp3", emptyList()))
    }

    @Test
    fun groupCountsSongsDirectlyInEachFolderSortedByPath() {
        val folders = MusicFolders.group(
            listOf(
                AudioFileLocation("$root/Music/b/1.mp3", "Music/b/"),
                AudioFileLocation("$root/Music/a/1.mp3", "Music/a/"),
                AudioFileLocation("$root/Music/b/2.mp3", "Music/b/"),
                AudioFileLocation("$root/Music/b/sub/3.mp3", "Music/b/sub/"),
            ),
        )
        assertEquals(listOf("$root/Music/a", "$root/Music/b", "$root/Music/b/sub"), folders.map { it.path })
        assertEquals(listOf(1L, 2L, 1L), folders.map { it.songCount })
        assertEquals("Music/b/", folders[1].relativePath)
    }
}
