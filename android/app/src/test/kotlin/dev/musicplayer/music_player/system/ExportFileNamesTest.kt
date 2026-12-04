package dev.musicplayer.music_player.system

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class ExportFileNamesTest {
    @Test
    fun plainNamesAreKept() {
        assertEquals("K-Pop mix.m3u8", ExportFileNames.sanitise("K-Pop mix.m3u8"))
        assertEquals("노래 목록.m3u", ExportFileNames.sanitise("노래 목록.m3u"))
    }

    @Test
    fun charactersAndroidRejectsBecomeUnderscores() {
        assertEquals("a_b_c_d_e_f_g_h_i_.txt", ExportFileNames.sanitise("a/b\\c:d*e?f\"g<h>i|.txt"))
        assertEquals("tab_new_line_.txt", ExportFileNames.sanitise("tab\tnew line\n.txt".replace(" ", "_")))
    }

    @Test
    fun pathTraversalCannotLeaveTheFolder() {
        assertEquals(".._.._secret.txt", ExportFileNames.sanitise("../../secret.txt"))
    }

    @Test
    fun spacesAtTheEndsAndTrailingDotsAreDropped() {
        assertEquals("Mix.m3u", ExportFileNames.sanitise("  Mix.m3u. "))
    }

    @Test
    fun namesWithNothingLeftAreRejected() {
        for (name in listOf("", "   ", ".", "..", "...")) {
            assertThrows("\"$name\"", InvalidFileNameException::class.java) { ExportFileNames.sanitise(name) }
        }
    }

    @Test
    fun longNamesAreShortenedBeforeTheExtension() {
        val name = "가".repeat(200) + ".m3u8" // 600 bytes of UTF-8 before the extension
        val shortened = ExportFileNames.sanitise(name)

        assertTrue(shortened.endsWith(".m3u8"))
        assertTrue(shortened.toByteArray(Charsets.UTF_8).size <= ExportFileNames.MAX_NAME_BYTES)
        assertEquals(83, shortened.removeSuffix(".m3u8").length) // 83 × 3 bytes + 5 = 254
    }

    @Test
    fun longNamesNeverSplitASurrogatePair() {
        val shortened = ExportFileNames.sanitise("🎵".repeat(100) + ".txt")

        assertTrue(shortened.removeSuffix(".txt").chunked(2).all { it == "🎵" })
    }

    @Test
    fun namesThatBecomeEqualAreRejectedTogether() {
        assertThrows(InvalidFileNameException::class.java) {
            ExportFileNames.sanitiseAll(listOf("a:b.txt", "a?b.txt"))
        }
        assertEquals(listOf("a.txt", "b.txt"), ExportFileNames.sanitiseAll(listOf("a.txt", "b.txt")))
    }
}
