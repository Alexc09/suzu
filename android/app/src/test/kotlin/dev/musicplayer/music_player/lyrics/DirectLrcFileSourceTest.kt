package dev.musicplayer.music_player.lyrics

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class DirectLrcFileSourceTest {
    @get:Rule
    val folder = TemporaryFolder()

    private var listings = 0

    private fun source(isKept: Boolean) = DirectLrcFileSource(LrcFolders(isKept)) { listings++; it.listFiles() }

    private fun DirectLrcFileSource.textOf(songName: String): String? =
        readLrcFile(SongFileLocation("primary", "Music", songName), File(folder.root, songName).path)?.decodeToString()

    @Test
    fun `finds the file of each song`() {
        File(folder.root, "one.lrc").writeText("first")
        File(folder.root, "two.LRC").writeText("second")
        File(folder.root, "three.txt").writeText("no lyrics")
        File(folder.root, "four.lrc").mkdir()
        for (isKept in listOf(false, true)) {
            val source = source(isKept)
            assertEquals("first", source.textOf("one.mp3"))
            assertEquals("second", source.textOf("two.flac"))
            for (none in listOf("three.mp3", "four.mp3", "One.mp3")) assertNull(none, source.textOf(none))
        }
    }

    @Test
    fun `a job over all songs lists a folder once`() {
        val source = source(isKept = true)
        for (number in 1..50) source.textOf("$number.mp3")
        assertEquals(1, listings)
    }

    @Test
    fun `a new file is seen at once without such a job`() {
        val source = source(isKept = false)
        assertNull(source.textOf("one.mp3"))
        File(folder.root, "one.lrc").writeText("first")
        assertEquals("first", source.textOf("one.mp3"))
    }
}
