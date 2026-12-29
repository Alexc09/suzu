package dev.musicplayer.music_player.fullbackup

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FullBackupPlanTest {
    private fun plan(vararg paths: String) = FullBackupPlan(NAME_RULES).plan(paths.toList())

    @Test
    fun aSongKeepsItsFolders() {
        val expected = PlannedSong("/storage/emulated/0/Music/Pop/曲.mp3", "music/Music/Pop/曲.mp3", "Music/Pop/", "曲.mp3")
        assertEquals(listOf(expected), plan("/storage/emulated/0/Music/Pop/曲.mp3"))
        assertEquals("music/one.mp3", plan("/storage/emulated/0/one.mp3").single().entry)
        assertEquals("", plan("/storage/emulated/0/one.mp3").single().relativePath)
    }

    @Test
    fun sameFolderAndNameOnPhoneAndCardGetTwoNames() {
        val paths = arrayOf(
            "/storage/1A2B-3C4D/Music/one.mp3",
            "/storage/emulated/0/Music/one.mp3",
            "/storage/5E6F-7A8B/Music/one.mp3",
        )
        val planned = plan(*paths)
        assertEquals(listOf("music (2)/Music/one.mp3", "music/Music/one.mp3", "music (3)/Music/one.mp3"), planned.map { it.entry })
        assertEquals(paths.toList(), planned.map { it.path })
        assertEquals(setOf("Music/"), planned.map { it.relativePath }.toSet())
    }

    @Test
    fun namesThatDifferOnlyInCaseGetTwoNames() {
        val planned = plan("/storage/emulated/0/Music/Café.mp3", "/storage/1A2B-3C4D/music/CAFE\u0301.mp3")
        assertEquals(listOf("music/Music/Café.mp3", "music (2)/music/CAFE\u0301.mp3"), planned.map { it.entry })
    }

    @Test
    fun aCardPathBeforeAndroid10KeepsNoStorageFolder() {
        val planned = plan("/storage/1A2B-3C4D/Songs/Rock/one.mp3").single()
        assertEquals("music/Songs/Rock/one.mp3", planned.entry)
        assertEquals("Songs/Rock/", planned.relativePath)
    }

    @Test
    fun aPathOutsideTheStorageKeepsItsFolders() {
        assertEquals("music/mnt/usb/one.mp3", plan("/mnt/usb/one.mp3").single().entry)
    }

    @Test
    fun namesTheReaderWouldRefuseAreChanged() {
        val planned = plan(
            "/storage/emulated/0/Music/a\\b/c\nd.mp3",
            "/storage/emulated/0/Music/a_b/c_d.mp3",
            "/storage/emulated/0/Music/../x.mp3",
            "/storage/emulated/0/Music/" + "曲".repeat(100) + ".flac",
            "/storage/emulated/0/Music/" + "🎵".repeat(100) + ".flac",
            "/storage/emulated/0/Music/\uD800.mp3",
            "/storage/emulated/0/" + "deep/".repeat(40) + "one.mp3",
            "/storage/emulated/0/" + "deep/".repeat(41) + "one.mp3",
        )
        assertEquals("music/Music/a_b/c_d.mp3", planned[0].entry)
        assertEquals("music (2)/Music/a_b/c_d.mp3", planned[1].entry)
        assertEquals("music/Music/__/x.mp3", planned[2].entry)
        assertEquals("曲".repeat(83) + ".flac", planned[3].fileName)
        assertEquals("🎵".repeat(62) + ".flac", planned[4].fileName)
        assertEquals("_.mp3", planned[5].fileName)
        assertEquals("music/" + "deep/".repeat(30) + "one.mp3", planned[6].entry)
        assertEquals("music (2)/" + "deep/".repeat(30) + "one.mp3", planned[7].entry)
        assertEquals(planned.size, planned.map { it.entry.lowercase() }.toSet().size)
        assertTrue(planned.all { NAME_RULES.isSafePath(it.entry) })
        assertTrue(planned.all { it.entry.substringAfter('/') == it.relativePath + it.fileName })
    }
}
