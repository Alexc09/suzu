package dev.musicplayer.music_player.fullbackup

import android.app.Application
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

@RunWith(RobolectricTestRunner::class)
class WrittenSongsNoteTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val file = File(app.noBackupFilesDir, "written-restored-songs")

    private fun note() = WrittenSongsNote(app) {}

    private fun found(vararg present: PresentFile): List<Boolean> {
        val songs = note().songsAmong(present.toList())
        return present.map { songs.has(it.path) }
    }

    @Test
    fun `only a file that is as large as it was written counts, and the others are forgotten`() {
        assertEquals(listOf(false), found(PresentFile("/a.mp3", 1)))
        for (name in listOf("a", "b", "c d")) note().add("/$name.mp3", 5)
        assertEquals(listOf(true, false, true), found(PresentFile("/A.mp3", 5), PresentFile("/b.mp3", 6), PresentFile("/c d.mp3", 5)))
        assertEquals("b is forgotten", listOf(false), found(PresentFile("/b.mp3", 5)))
        assertEquals("and nothing stays of files that are gone", 0L, file.length())
        note().add("/a.mp3", 5)
        note().forgetAll()
        note().forgetAll()
        assertEquals(listOf(false), found(PresentFile("/a.mp3", 5)))
    }

    @Test
    fun `an app closed at any byte of a line loses that song alone`() {
        val line = "\n7 /second.mp3\n"
        for (kept in 0..line.length) {
            note().forgetAll()
            note().add("/first.mp3", 5)
            file.appendText(line.take(kept))
            note().add("/third.mp3", 6)
            val isWhole = kept >= line.length - 1
            assertEquals("$kept", listOf(true, isWhole, true), found(PresentFile("/first.mp3", 5), PresentFile("/second.mp3", 7), PresentFile("/third.mp3", 6)))
        }
    }

    @Test(timeout = 20_000)
    fun `thousands of songs`() {
        val songs = List(20_000) { PresentFile("/storage/emulated/0/Music/$it.mp3", it.toLong()) }
        for (song in songs) note().add(song.path, song.sizeBytes)
        assertEquals(songs.size, found(*songs.toTypedArray()).count { it })
    }
}
