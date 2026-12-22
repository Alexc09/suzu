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

    private fun isAccepted(key: String, asked: List<String>, found: List<String>?): Boolean {
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("T")), 1000, emptyList())
        val after = before.copy(properties = before.properties + listOfNotNull(found?.let { key to it }))
        return TagFileRules.readsBackAsExpected(before, after, mapOf(key to asked))
    }

    @Test
    fun aValueKeptInTheFormatsOwnWayIsTheAskedOne() {
        assertTrue(isAccepted("TRACKNUMBER", listOf("03"), listOf("3")))
        assertTrue(isAccepted("TRACKNUMBER", listOf("03/012"), listOf("3/12")))
        assertTrue(isAccepted("TRACKNUMBER", listOf("3/0"), listOf("3")))
        assertTrue(isAccepted("LYRICS", listOf("One\r\nTwo\rThree\n"), listOf("One\nTwo\nThree")))
        assertTrue(isAccepted("ALBUM", listOf(" A "), listOf("A")))
        assertTrue(isAccepted("ALBUM", listOf(""), null))
        assertTrue(isAccepted("ARTIST", listOf("A", "", "B"), listOf("A", "B")))
        assertTrue(isAccepted("GENRE", listOf("80"), listOf("Folk")))
        assertTrue(isAccepted("GENRE", listOf("300"), null))
        assertTrue(isAccepted("DATE", listOf("2016"), listOf("2016")))
    }

    @Test
    fun anotherValueIsStillRefused() {
        assertFalse(isAccepted("TRACKNUMBER", listOf("03"), listOf("4")))
        assertFalse(isAccepted("TRACKNUMBER", listOf("3/12"), listOf("3")))
        assertFalse(isAccepted("TRACKNUMBER", listOf("30"), listOf("3")))
        assertFalse(isAccepted("TRACKNUMBER", listOf("3"), null))
        assertFalse(isAccepted("DATE", listOf("2016"), listOf("2017")))
        assertFalse(isAccepted("TITLE", listOf("03"), listOf("3")))
        assertFalse(isAccepted("ALBUM", listOf("A"), null))
        assertFalse(isAccepted("ALBUM", emptyList(), listOf("A")))
        assertFalse(isAccepted("ARTIST", listOf("A", "B"), listOf("A")))
        assertFalse(isAccepted("GENRE", listOf("Rock", "80"), listOf("Folk")))
        assertFalse(isAccepted("LYRICS", listOf("One\nTwo"), listOf("One")))
    }

    @Test
    fun anEmptyTagThatTheFormatDropsDoesNotStopTheSave() {
        val before = FileTagSnapshot(mapOf("COMMENT" to listOf(""), "ISRC" to listOf("X")), 1000, emptyList())
        val edits = mapOf("TITLE" to listOf("T"))
        val good = before.copy(properties = mapOf("TITLE" to listOf("T"), "ISRC" to listOf("X")))
        assertTrue(TagFileRules.readsBackAsExpected(before, good, edits))
        val lost = before.copy(properties = mapOf("TITLE" to listOf("T"), "COMMENT" to listOf("")))
        assertFalse(TagFileRules.readsBackAsExpected(before, lost, edits))
    }
}
