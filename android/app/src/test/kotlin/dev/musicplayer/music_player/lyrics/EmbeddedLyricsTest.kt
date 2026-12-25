package dev.musicplayer.music_player.lyrics

import androidx.media3.extractor.metadata.id3.BinaryFrame
import androidx.media3.extractor.metadata.id3.TextInformationFrame
import androidx.media3.extractor.metadata.vorbis.VorbisComment
import org.junit.Assert.assertEquals
import org.junit.Test

class EmbeddedLyricsTest {
    private val utf8 = 3.toByte()

    private fun uslt(text: String) =
        BinaryFrame("USLT", byteArrayOf(utf8) + "eng".toByteArray() + byteArrayOf(0) + text.toByteArray())

    private fun sylt(text: String, startMs: Int) = BinaryFrame(
        "SYLT",
        byteArrayOf(utf8) + "eng".toByteArray() + byteArrayOf(2, 1, 0) + text.toByteArray() +
            byteArrayOf(0, 0, 0, 0, startMs.toByte()),
    )

    @Test
    fun id3FramesGiveTextAndTimedLines() {
        val lyrics = EmbeddedLyrics.fromTagEntries(
            listOf(TextInformationFrame("TIT2", null, "Made Up Title"), uslt("made up words"), sylt("made up", 7)),
        )
        assertEquals(EmbeddedLyrics("made up words", listOf(TimedLyric(7, "made up"))), lyrics)
    }

    @Test
    fun firstNonEmptyLyricsWin() {
        val lyrics = EmbeddedLyrics.fromTagEntries(listOf(uslt(" "), uslt("second"), uslt("third")))
        assertEquals("second", lyrics.text)
    }

    @Test
    fun mp4LyricsAtomComesAsAUsltTextFrame() {
        val lyrics = EmbeddedLyrics.fromTagEntries(listOf(TextInformationFrame("USLT", null, "mp4 words")))
        assertEquals(EmbeddedLyrics("mp4 words", null), lyrics)
    }

    @Test
    fun vorbisCommentsInAnyCase() {
        assertEquals("flac words", EmbeddedLyrics.fromTagEntries(listOf(VorbisComment("LYRICS", "flac words"))).text)
        assertEquals("ogg words", EmbeddedLyrics.fromTagEntries(listOf(VorbisComment("unsyncedlyrics", "ogg words"))).text)
        assertEquals(null, EmbeddedLyrics.fromTagEntries(listOf(VorbisComment("COMMENT", "not lyrics"))).text)
    }

    @Test
    fun id3UserTextFrameNamedLyrics() {
        val lyrics = EmbeddedLyrics.fromTagEntries(listOf(TextInformationFrame("TXXX", "Lyrics", "user words")))
        assertEquals("user words", lyrics.text)
        val other = EmbeddedLyrics.fromTagEntries(listOf(TextInformationFrame("TXXX", "MOOD", "calm")))
        assertEquals(null, other.text)
    }

    @Test
    fun textOverTheLimitCountsAsEmptyInEveryKindOfTag() {
        val tooLong = "x".repeat(LyricsText.MAX_LYRICS_BYTES + 1)
        for (entry in listOf(
            uslt(tooLong),
            TextInformationFrame("USLT", null, tooLong),
            TextInformationFrame("TXXX", "LYRICS", tooLong),
            VorbisComment("LYRICS", tooLong),
        )) {
            assertEquals("next", EmbeddedLyrics.fromTagEntries(listOf(entry, uslt("next"))).text)
        }
        val longest = tooLong.drop(1)
        assertEquals(longest, EmbeddedLyrics.fromTagEntries(listOf(VorbisComment("LYRICS", longest))).text)
    }

    @Test
    fun syncedLyricsOverTheLimitCountAsEmpty() {
        val tooLong = sylt("x".repeat(LyricsText.MAX_LYRICS_BYTES), 7)
        val lyrics = EmbeddedLyrics.fromTagEntries(listOf(tooLong, sylt("next", 7)))
        assertEquals(listOf(TimedLyric(7, "next")), lyrics.timedLines)
    }

    @Test
    fun noLyricsGivesNone() {
        assertEquals(EmbeddedLyrics.NONE, EmbeddedLyrics.fromTagEntries(emptyList()))
    }
}
