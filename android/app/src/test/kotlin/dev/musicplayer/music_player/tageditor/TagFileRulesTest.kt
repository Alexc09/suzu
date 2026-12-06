package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TagFileRulesTest {
    @Test
    fun refusesFileTypesTagLibShouldNotWrite() {
        for (name in listOf("a.wav", "a.WMA", "a.aac", "noext", "a.mp3.part")) {
            assertEquals(name, TagFileProblem.UNSUPPORTED_FILE_TYPE, TagFileRules.problemBeforeWriting(name, 36))
        }
    }

    @Test
    fun acceptsTheDesignsFormatsFromAndroid11() {
        for (name in listOf("a.mp3", "a.M4A", "a.mp4", "a.flac", "a.ogg", "a.oga", "a.opus")) {
            assertNull(name, TagFileRules.problemBeforeWriting(name, 30))
            assertEquals(name, TagFileProblem.ANDROID_TOO_OLD, TagFileRules.problemBeforeWriting(name, 29))
        }
    }

    @Test
    fun needsTwiceTheFileSizeFree() {
        assertTrue(TagFileRules.hasRoomForCopies(freeBytes = 200, fileSizeBytes = 100))
        assertFalse(TagFileRules.hasRoomForCopies(freeBytes = 199, fileSizeBytes = 100))
    }

    @Test
    fun mergeKeepsEveryOtherKeyAndRemovesEmptiedOnes() {
        val existing = mapOf("TITLE" to listOf("Old"), "LYRICS" to listOf("la"), "GENRE" to listOf("Pop"))
        val merged = TagFileRules.merged(existing, mapOf("TITLE" to listOf("New"), "GENRE" to emptyList(),
            "ARTIST" to listOf("A", "B")))
        assertEquals(mapOf("TITLE" to listOf("New"), "LYRICS" to listOf("la"), "ARTIST" to listOf("A", "B")), merged)
    }

    @Test
    fun readBackFailsWhenAnythingElseChanged() {
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("Old"), "LYRICS" to listOf("la")), 1000, 1)
        val edits = mapOf("TITLE" to listOf("New"))
        val good = before.copy(properties = mapOf("TITLE" to listOf("New"), "LYRICS" to listOf("la")))
        assertTrue(TagFileRules.readsBackAsExpected(before, good, edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, good.copy(properties = mapOf("TITLE" to listOf("New"))), edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, good.copy(audioLengthMs = 999), edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, good.copy(pictureCount = 0), edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, before, edits))
    }
}
