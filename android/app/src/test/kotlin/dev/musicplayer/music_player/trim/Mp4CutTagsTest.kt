package dev.musicplayer.music_player.trim

import org.junit.Assert.assertEquals
import org.junit.Test

class Mp4CutTagsTest {
    @Test
    fun theNoteAboutTheOldEndsGoesAndEveryOtherTagStays() {
        val tags = mapOf("TITLE" to listOf("One"), "ITUNNORM" to listOf("0"), "MADE UP" to listOf("x"))
        // As TagLib names it, and as it stands in the file.
        for (note in listOf("ITUNSMPB", "----:com.apple.iTunes:iTunSMPB")) {
            assertEquals(tags, Mp4AudioCutter.stillTrueAfterCut(tags + (note to listOf(" 00000000 00000840"))))
        }
    }
}
