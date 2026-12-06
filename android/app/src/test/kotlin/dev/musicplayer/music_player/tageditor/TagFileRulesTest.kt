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
        val cover = CoverPicture(byteArrayOf(1, 2), "image/jpeg")
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("Old"), "LYRICS" to listOf("la")), 1000, listOf(cover))
        val edits = mapOf("TITLE" to listOf("New"))
        val good = before.copy(properties = mapOf("TITLE" to listOf("New"), "LYRICS" to listOf("la")))
        assertTrue(TagFileRules.readsBackAsExpected(before, good, edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, good.copy(properties = mapOf("TITLE" to listOf("New"))), edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, good.copy(audioLengthMs = 999), edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, good.copy(pictures = emptyList()), edits))
        assertFalse(TagFileRules.readsBackAsExpected(before, before, edits))
    }

    @Test
    fun aWrittenCoverMustReadBackByteForByte() {
        val old = CoverPicture(byteArrayOf(1, 2), "image/jpeg")
        val new = CoverPicture(byteArrayOf(3, 4, 5), "image/png")
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("A")), 1000, listOf(old))
        val after = before.copy(pictures = listOf(CoverPicture(byteArrayOf(3, 4, 5), "image/png")))
        assertTrue(TagFileRules.readsBackAsExpected(before, after, emptyMap(), listOf(new)))
        val changedByte = before.copy(pictures = listOf(CoverPicture(byteArrayOf(3, 4, 6), "image/png")))
        assertFalse(TagFileRules.readsBackAsExpected(before, changedByte, emptyMap(), listOf(new)))
        assertFalse(TagFileRules.readsBackAsExpected(before, before, emptyMap(), listOf(new)))
        assertTrue(TagFileRules.readsBackAsExpected(before, before.copy(pictures = emptyList()), emptyMap(), emptyList()))
    }

    @Test
    fun lyricsAreEditable() {
        assertEquals(mapOf("LYRICS" to listOf("la")), TagFileRules.editableOnly(mapOf("LYRICS" to listOf("la"), "COMMENT" to listOf("x"))))
    }

    @Test
    fun largeOrUnusualImagesAreScaledDownToJpeg() {
        assertTrue(CoverImageRules.isKeptAsIs("image/png", 1200, 800))
        assertFalse(CoverImageRules.isKeptAsIs("image/png", 1201, 800))
        assertFalse(CoverImageRules.isKeptAsIs("image/heic", 500, 500))
        assertEquals(1200 to 900, CoverImageRules.scaledSize(4000, 3000))
        assertEquals(500 to 400, CoverImageRules.scaledSize(500, 400))
        assertEquals(2, CoverImageRules.sampleSize(4000, 3000))
        assertEquals(1, CoverImageRules.sampleSize(2000, 1000))
    }
}
