package dev.musicplayer.music_player.lyrics

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.io.ByteArrayOutputStream

class Id3LyricsFramesTest {
    @Test
    fun unsyncedLatin1SkipsLanguageAndDescriptor() {
        val frame = frame {
            byte(LATIN1); ascii("eng"); text("desc", Charsets.ISO_8859_1, 1)
            raw("Café line one\nline two".toByteArray(Charsets.ISO_8859_1))
        }
        assertEquals("Café line one\nline two", Id3LyricsFrames.parseUnsynced(frame))
    }

    @Test
    fun unsyncedUtf16WithByteOrderMarksInLittleEndian() {
        val frame = frame {
            byte(UTF16_BOM); ascii("eng")
            raw(LE_BOM); raw("d".toByteArray(Charsets.UTF_16LE)); raw(ByteArray(2))
            raw(LE_BOM); raw("あ made up".toByteArray(Charsets.UTF_16LE))
        }
        assertEquals("あ made up", Id3LyricsFrames.parseUnsynced(frame))
    }

    @Test
    fun unsyncedUtf16TerminatorIsFoundOnACharacterBoundary() {
        // "Ā" is 00 01 in big endian: its zero byte must not end the descriptor.
        val frame = frame {
            byte(UTF16_BE); ascii("eng"); text("Ā", Charsets.UTF_16BE, 2)
            raw("made up".toByteArray(Charsets.UTF_16BE))
        }
        assertEquals("made up", Id3LyricsFrames.parseUnsynced(frame))
    }

    @Test
    fun unsyncedUtf8DropsTrailingTerminator() {
        val frame = frame {
            byte(UTF8); ascii("jpn"); text("", Charsets.UTF_8, 1)
            raw("歌 made up".toByteArray(Charsets.UTF_8)); byte(0)
        }
        assertEquals("歌 made up", Id3LyricsFrames.parseUnsynced(frame))
    }

    @Test
    fun unsyncedIsNullWhenBrokenOrEmpty() {
        assertNull(Id3LyricsFrames.parseUnsynced(byteArrayOf()))
        assertNull(Id3LyricsFrames.parseUnsynced(frame { byte(UNKNOWN_ENCODING); ascii("eng"); byte(0); ascii("x") }))
        assertNull(Id3LyricsFrames.parseUnsynced(frame { byte(UTF8); ascii("en") }))
        assertNull(Id3LyricsFrames.parseUnsynced(frame { byte(UTF8); ascii("eng"); ascii("no terminator") }))
        assertNull(Id3LyricsFrames.parseUnsynced(frame { byte(UTF8); ascii("eng"); byte(0); ascii("  \n") }))
    }

    @Test
    fun syncedWithTooManyEntriesIsNull() {
        fun entries(count: Int) = Array(count) { "la" to it.toLong() }
        val most = Id3LyricsFrames.MAX_SYNCED_ENTRIES
        val longest = synced(MILLISECONDS, LYRICS, Charsets.UTF_8, UTF8, 1, *entries(most))
        assertEquals(most, Id3LyricsFrames.parseSynced(longest)?.size)
        assertNull(Id3LyricsFrames.parseSynced(synced(MILLISECONDS, LYRICS, Charsets.UTF_8, UTF8, 1, *entries(most + 1))))
    }

    @Test
    fun syncedReadsMillisecondLinesInFileOrder() {
        val frame = synced(MILLISECONDS, LYRICS, Charsets.UTF_8, UTF8, 1, "made up one" to 500L, "\nmade up two" to 2_000L)
        assertEquals(
            listOf(TimedLyric(500, "made up one"), TimedLyric(2_000, "\nmade up two")),
            Id3LyricsFrames.parseSynced(frame),
        )
    }

    @Test
    fun syncedReadsUtf16LinesAndFullUnsignedTimestamps() {
        val frame = frame {
            byte(UTF16_BE); ascii("eng"); byte(MILLISECONDS); byte(LYRICS); raw(ByteArray(2))
            text("made up", Charsets.UTF_16BE, 2); uint32(0xFFFF_FFFFL)
        }
        assertEquals(listOf(TimedLyric(0xFFFF_FFFFL, "made up")), Id3LyricsFrames.parseSynced(frame))
    }

    @Test
    fun syncedSkipsMpegFrameTimingAndNonLyricsContent() {
        assertNull(Id3LyricsFrames.parseSynced(synced(MPEG_FRAMES, LYRICS, Charsets.UTF_8, UTF8, 1, "x" to 1L)))
        assertNull(Id3LyricsFrames.parseSynced(synced(MILLISECONDS, CHORDS, Charsets.UTF_8, UTF8, 1, "Am" to 1L)))
    }

    @Test
    fun syncedKeepsCompleteLinesBeforeACutOffEnd() {
        val whole = synced(MILLISECONDS, LYRICS, Charsets.UTF_8, UTF8, 1, "made up" to 10L, "cut" to 20L)
        val cut = whole.copyOf(whole.size - 2)
        assertEquals(listOf(TimedLyric(10, "made up")), Id3LyricsFrames.parseSynced(cut))
    }

    @Test
    fun syncedIsNullWithoutWords() {
        assertNull(Id3LyricsFrames.parseSynced(synced(MILLISECONDS, LYRICS, Charsets.UTF_8, UTF8, 1)))
        assertNull(Id3LyricsFrames.parseSynced(synced(MILLISECONDS, OTHER, Charsets.UTF_8, UTF8, 1, " " to 5L)))
    }

    private fun synced(
        timestampFormat: Int,
        contentType: Int,
        charset: java.nio.charset.Charset,
        encoding: Int,
        terminatorBytes: Int,
        vararg lines: Pair<String, Long>,
    ): ByteArray = frame {
        byte(encoding); ascii("eng"); byte(timestampFormat); byte(contentType)
        text("", charset, terminatorBytes)
        for ((line, startMs) in lines) { text(line, charset, terminatorBytes); uint32(startMs) }
    }

    private class FrameBuilder {
        val out = ByteArrayOutputStream()
        fun byte(value: Int) = out.write(value)
        fun raw(bytes: ByteArray) = out.write(bytes)
        fun ascii(value: String) = raw(value.toByteArray(Charsets.US_ASCII))
        fun text(value: String, charset: java.nio.charset.Charset, terminatorBytes: Int) {
            raw(value.toByteArray(charset)); raw(ByteArray(terminatorBytes))
        }
        fun uint32(value: Long) = (3 downTo 0).forEach { byte(((value shr (it * 8)) and 0xFF).toInt()) }
    }

    private fun frame(build: FrameBuilder.() -> Unit): ByteArray = FrameBuilder().apply(build).out.toByteArray()

    private companion object {
        const val LATIN1 = 0
        const val UTF16_BOM = 1
        const val UTF16_BE = 2
        const val UTF8 = 3
        const val UNKNOWN_ENCODING = 9
        const val MPEG_FRAMES = 1
        const val MILLISECONDS = 2
        const val OTHER = 0
        const val LYRICS = 1
        const val CHORDS = 5
        val LE_BOM = byteArrayOf(0xFF.toByte(), 0xFE.toByte())
    }
}
