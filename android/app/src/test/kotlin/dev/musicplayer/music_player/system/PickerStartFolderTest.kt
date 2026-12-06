package dev.musicplayer.music_player.system

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

class PickerStartFolderTest {
    @get:Rule
    val storage = TemporaryFolder()

    @Test
    fun makesAMissingStartFolderWithItsParents() {
        val root = storage.root
        assertTrue(PickerStartFolder.ensureExists(root, "/Music/Playlists/"))
        assertTrue(File(root, "Music/Playlists").isDirectory)
    }

    @Test
    fun leavesAnExistingFolderAndItsFilesAlone() {
        val playlists = File(storage.root, "Music/Playlists").apply { mkdirs() }
        val file = File(playlists, "Road trip.m3u8").apply { writeText("#EXTM3U\n") }
        assertTrue(PickerStartFolder.ensureExists(storage.root, "Music/Playlists"))
        assertTrue(file.readText() == "#EXTM3U\n")
    }

    @Test
    fun aFolderItCannotMakeIsQuietlyFalse() {
        // A file where the folder should be: mkdirs fails without throwing.
        File(storage.root, "Music").writeText("not a folder")
        assertFalse(PickerStartFolder.ensureExists(storage.root, "Music/Playlists"))
    }
}
