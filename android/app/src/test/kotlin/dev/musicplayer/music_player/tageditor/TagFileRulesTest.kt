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
        assertTrue(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), good, edits))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), good.copy(properties = mapOf("TITLE" to listOf("New"))), edits))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), good.copy(audioLengthMs = 999), edits))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), good.copy(pictures = emptyList()), edits))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), before, edits))
    }

    @Test
    fun aWrittenCoverMustReadBackByteForByte() {
        val old = CoverPicture(byteArrayOf(1, 2), "image/jpeg")
        val new = CoverPicture(byteArrayOf(3, 4, 5), "image/png")
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("A")), 1000, listOf(old))
        val after = before.copy(pictures = listOf(CoverPicture(byteArrayOf(3, 4, 5), "image/png")))
        assertTrue(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), after, emptyMap(), listOf(new)))
        val changedByte = before.copy(pictures = listOf(CoverPicture(byteArrayOf(3, 4, 6), "image/png")))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), changedByte, emptyMap(), listOf(new)))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), before, emptyMap(), listOf(new)))
        assertTrue(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), before.copy(pictures = emptyList()), emptyMap(), emptyList()))
    }

    /** Whether a save of the cover [asked] is accepted when the file gives back [found]. */
    private fun isCoverAccepted(file: String, asked: CoverPicture, found: CoverPicture): Boolean {
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("A")), 1000, emptyList())
        return TagFileRules.readsBackAsExpected(file, TagsBeforeWrite(before), before.copy(pictures = listOf(found)), emptyMap(), listOf(asked))
    }

    /** What TagLib reads from an M4A: it has no place for a picture's type or description. */
    private fun fromM4a(vararg bytes: Byte, mimeType: String) = CoverPicture(bytes, mimeType, pictureType = "", description = "")

    @Test
    fun anM4aKeepsOnlyTheBytesAndTheKindOfImage() {
        val asked = CoverPicture(byteArrayOf(3, 4), "image/png", description = "front")
        for (file in listOf("a.m4a", "a.mp4", "a.M4A")) {
            assertTrue(file, isCoverAccepted(file, asked, fromM4a(3, 4, mimeType = "image/png")))
            assertFalse(file, isCoverAccepted(file, asked, fromM4a(3, 5, mimeType = "image/png")))
            assertFalse(file, isCoverAccepted(file, asked, fromM4a(3, 4, 0, mimeType = "image/png")))
            assertFalse(file, isCoverAccepted(file, asked, fromM4a(3, 4, mimeType = "image/jpeg")))
            assertFalse(file, isCoverAccepted(file, asked, fromM4a(3, 4, mimeType = "image/")))
        }
    }

    @Test
    fun anM4aHasNoNameForOtherKindsOfImages() {
        val webp = CoverPicture(byteArrayOf(3, 4), "image/webp")
        assertTrue(isCoverAccepted("a.m4a", webp, fromM4a(3, 4, mimeType = "image/")))
        assertFalse("a wrong name", isCoverAccepted("a.m4a", webp, fromM4a(3, 4, mimeType = "image/jpeg")))
        // Undo of a cover that had no name in the file.
        assertTrue(isCoverAccepted("a.m4a", fromM4a(3, 4, mimeType = "image/"), fromM4a(3, 4, mimeType = "image/")))
    }

    @Test
    fun theOtherTypesKeepEverythingOfACover() {
        val asked = CoverPicture(byteArrayOf(3, 4), "image/png", "Back Cover", "text")
        for (file in listOf("a.mp3", "a.flac", "a.ogg", "a.oga", "a.opus", "a.wav")) {
            fun isAccepted(mimeType: String = "image/png", type: String = "Back Cover", description: String = "text") =
                isCoverAccepted(file, asked, CoverPicture(byteArrayOf(3, 4), mimeType, type, description))
            assertTrue(file, isAccepted())
            assertFalse(file, isAccepted(mimeType = "image/"))
            assertFalse(file, isAccepted(type = ""))
            assertFalse(file, isAccepted(description = ""))
        }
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

    private fun isAccepted(
        key: String,
        asked: List<String>,
        found: List<String>?,
        file: String = "a.mp3",
        old: List<String>? = null,
    ): Boolean {
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("T")) + listOfNotNull(old?.let { key to it }), 1000, emptyList())
        val after = before.copy(properties = before.properties - key + listOfNotNull(found?.let { key to it }))
        return TagFileRules.readsBackAsExpected(file, TagsBeforeWrite(before), after, mapOf(key to asked))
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
        assertTrue(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), good, edits))
        val lost = before.copy(properties = mapOf("TITLE" to listOf("T"), "COMMENT" to listOf("")))
        assertFalse(TagFileRules.readsBackAsExpected("a.mp3", TagsBeforeWrite(before), lost, edits))
    }

    @Test
    fun aGenreNumberIsOnlyItsOwnNameAndOnlyInAnMp3() {
        for (file in listOf("a.mp3", "a.m4a", "a.flac", "a.ogg", "a.opus")) {
            assertFalse(file, isAccepted("GENRE", listOf("80"), listOf("Rock"), file, old = listOf("Rock")))
            assertFalse(file, isAccepted("GENRE", listOf("Rock", "80"), listOf("Rock"), file))
            assertEquals(file, file == "a.mp3", isAccepted("GENRE", listOf("80"), listOf("Folk"), file))
            assertEquals(file, file != "a.mp3", isAccepted("GENRE", listOf("80"), listOf("80"), file))
        }
        // The old name is right when the number means it.
        assertTrue(isAccepted("GENRE", listOf("17"), listOf("Rock"), old = listOf("Rock")))
        assertTrue(isAccepted("GENRE", listOf("80", "Pop", "300"), listOf("Folk", "Pop", "")))
        assertTrue(isAccepted("GENRE", listOf("191"), listOf("Psybient")))
        assertTrue(isAccepted("GENRE", listOf("192"), null))
        assertFalse(isAccepted("GENRE", listOf("300"), listOf("Rock"), old = listOf("Rock")))
    }

    @Test
    fun id3KeepsDateAndTimeWithASpace() {
        assertTrue(isAccepted("DATE", listOf("2004-05-01T10:00"), listOf("2004-05-01 10:00")))
        assertFalse(isAccepted("DATE", listOf("2004-05-01T10:00"), listOf("2004-05-01 10:00"), "a.flac"))
    }

    /** Whether a save of the title is accepted when the untouched tag [key] went from [old] to [found]. */
    private fun isKept(key: String, old: List<String>, found: List<String>, file: String): Boolean {
        val before = FileTagSnapshot(mapOf("TITLE" to listOf("T"), key to old), 1000, emptyList())
        val after = before.copy(properties = mapOf("TITLE" to listOf("New"), key to found))
        return TagFileRules.readsBackAsExpected(file, TagsBeforeWrite(before), after, mapOf("TITLE" to listOf("New")))
    }

    @Test
    fun aTagNobodyEditedKeepsItsValues() {
        for (file in listOf("a.mp3", "a.m4a", "a.flac", "a.ogg", "a.opus")) {
            assertFalse(file, isKept("COMMENT", listOf("a", "b"), listOf("a"), file))
            assertFalse(file, isKept("COMPOSER", listOf("long text"), listOf("lo"), file))
            assertFalse(file, isKept("GENRE", listOf("Rock"), listOf("Pop"), file))
            assertTrue(file, isKept("COMMENT", listOf(" a\r\nb ", ""), listOf("a\nb"), file))
        }
    }

    /** Each case is what TagLib 1.0.5 did to a made-up MP3 (with an APE tag, or an old ID3v1 tag). */
    @Test
    fun whatTagLibItselfChangesInAnMp3DoesNotStopTheSave() {
        assertTrue(isKept("COMMENT", listOf("two", "one"), listOf("two", "one", "two"), "a.mp3"))
        assertTrue(isKept("ARRANGER", listOf("X, Y"), listOf("X", " Y"), "a.mp3"))
        assertTrue(isKept("PERFORMER:GUITAR", listOf("G,H"), listOf("G", "H"), "a.mp3"))
        assertTrue(isKept("DATE", listOf("2004-05-01T10:00:00"), listOf("2004-05-01 10:00:00"), "a.mp3"))
        assertTrue(
            isKept("GENRE", listOf("80", "Rock", "(17)", "(80)Weird"), listOf("Folk", "Rock", "Rock", "Folk", "Weird"), "a.mp3"),
        )
        assertTrue(isKept("GENRE", listOf("80", "Rock"), listOf("80", "Rock"), "a.mp3"))
        // Damaged text is not one of them.
        assertFalse(isKept("URL", listOf("漢字 é"), listOf("W é"), "a.mp3"))
        assertFalse(isKept("ARRANGER", listOf("X, Y"), listOf("X"), "a.mp3"))
    }

    @Test
    fun everyNumberedGenreHasItsName() {
        assertEquals(192, ID3_GENRE_NAMES.size)
        assertEquals("Folk", ID3_GENRE_NAMES[80])
        assertEquals("Psybient", ID3_GENRE_NAMES[191])
    }
}
