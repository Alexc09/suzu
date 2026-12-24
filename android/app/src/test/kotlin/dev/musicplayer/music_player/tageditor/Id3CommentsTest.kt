package dev.musicplayer.music_player.tageditor

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class Id3CommentsTest {
    /** The comment frames of an MP3, changed by a save as TagLib 2.1.1 to 2.3.2 does it. */
    private class Mp3(private var frames: List<Frame>) {
        data class Frame(val isComm: Boolean, val texts: List<String>)

        var savesLeft = Int.MAX_VALUE
        val comments get() = frames.flatMap { it.texts }

        fun write(properties: Map<String, List<String>>): Boolean {
            if (savesLeft-- <= 0) return false
            val asked = listOf("COMMENT", "COMMENT:COMMENT").mapNotNull { key -> properties[key]?.let { key to it } }.toMap(LinkedHashMap())
            // A frame that holds exactly what is asked for stays as it is.
            val kept = frames.filter { frame -> (asked["COMMENT"] == frame.texts).also { if (it) asked -= "COMMENT" } }
            frames = kept + asked.map { (_, texts) -> Frame(isComm = texts.size == 1, texts) }
            val forOldTag = properties["COMMENT"]?.first().orEmpty()
            val firstComm = frames.firstOrNull { it.isComm }?.texts?.first().orEmpty()
            if (firstComm.isEmpty()) {
                frames = frames.filterNot { it.isComm }
                if (forOldTag.isNotEmpty()) frames = frames + Frame(isComm = true, listOf(forOldTag))
            }
            return true
        }
    }

    private fun comm(vararg texts: String) = Mp3(texts.map { Mp3.Frame(isComm = true, listOf(it)) })

    private fun textFrame(vararg texts: String) = Mp3(listOf(Mp3.Frame(isComm = false, texts.toList())))

    private fun save(song: Mp3) =
        Id3Comments.save(mapOf("TITLE" to listOf("T"), "COMMENT" to song.comments), song::write, song::comments)

    private fun assertStaysAt(expected: List<String>, song: Mp3) = repeat(4) {
        assertTrue(save(song))
        assertEquals("save ${it + 1}", expected, song.comments)
    }

    @Test
    fun severalCommentsStayAsTheyAreAtEverySave() {
        for (comments in listOf(arrayOf("a", "b"), arrayOf("a comment longer than the 28 letters of the old tag", "b", "c", "d"))) {
            assertStaysAt(comments.toList(), comm(*comments))
            assertStaysAt(comments.toList(), textFrame(*comments))
        }
    }

    @Test
    fun commentsThatAreAlikeAllStay() {
        assertStaysAt(listOf("a", "a"), comm("a", "a"))
        assertStaysAt(listOf("a", "b", "a"), comm("a", "b", "a"))
    }

    @Test
    fun oneCommentStaysOneInWhateverFrameItWas() {
        assertStaysAt(listOf("a"), comm("a"))
        assertStaysAt(listOf("a"), textFrame("a"))
    }

    @Test
    fun anEmptyCommentTakesNoOtherWithIt() {
        assertStaysAt(listOf("a", "b"), comm("", "a", "b"))
        assertStaysAt(listOf("a"), comm("a", ""))
    }

    @Test
    fun aWriteThatFailsIsReported() {
        for (saves in 0..2) assertFalse("$saves", save(textFrame("a").apply { savesLeft = saves }))
        assertFalse(save(comm("a", "b").apply { savesLeft = 0 }))
    }

    @Test
    fun tagsWithoutCommentsOrWithATagOfThatNameAreWrittenAsTheyAre() {
        for (properties in listOf(
            mapOf("TITLE" to listOf("T")),
            mapOf("COMMENT" to listOf("a", "b"), "COMMENT:COMMENT" to listOf("c", "d")),
        )) {
            val written = mutableListOf<Map<String, List<String>>>()
            assertTrue(Id3Comments.save(properties, { written += it; true }, { emptyList() }))
            assertEquals(listOf(properties), written)
        }
    }
}
