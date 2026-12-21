package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.trim.TestMp3
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.ByteArrayInputStream

class SongFileTypeTest {
    private fun bytes(vararg parts: Any): ByteArray = parts.fold(ByteArray(0)) { bytes, part ->
        bytes + when (part) {
            is String -> part.toByteArray(Charsets.ISO_8859_1)
            is Int -> byteArrayOf(part.toByte())
            is ByteArray -> part
            else -> error("bad part")
        }
    }

    /** The type of a file named `.[named]` that starts with [parts] (and some zeros after). */
    private fun type(named: String, vararg parts: Any): String =
        SongFileType.extensionOf(named, ByteArrayInputStream(bytes(*parts) + ByteArray(SongFileType.HEAD_BYTES)))

    /** An ID3v2 tag with a [bodyBytes]-byte body, as long as a cover picture can make it. */
    private fun id3(bodyBytes: Int): ByteArray = TestMp3.id3v2("x".repeat(bodyBytes))

    @Test
    fun theFirstBytesSayWhatTheFileHolds() {
        val mp4 = bytes(0, 0, 0, 0x20, "ftypisom")
        assertEquals("m4a", type("mp3", mp4))
        assertEquals("mp4", type("mp4", mp4))
        assertEquals("m4a", type("aac", mp4))
        assertEquals("m4a", type("ogg", mp4))
        assertEquals("flac", type("mp3", "fLaC"))
        assertEquals("ogg", type("mp3", "OggS"))
        assertEquals("opus", type("opus", "OggS"))
        assertEquals("wav", type("mp3", "RIFF", 0, 0, 0, 0, "WAVE"))
        assertEquals("mp3", type("m4a", 0xFF, 0xFB, 0x90))
    }

    @Test
    fun theBytesAfterTheId3TagsSayWhatTheFileHolds() {
        // MPEG frames behind one or two tags (the second one longer than a first read).
        assertEquals("mp3", type("m4a", id3(20), TestMp3.FRAME_HEADER))
        assertEquals("mp3", type("m4a", id3(0), id3(300_000), TestMp3.FRAME_HEADER))
        // A FLAC file some rippers wrote with an ID3 tag before its `fLaC`.
        assertEquals("flac", type("flac", id3(5000), "fLaC"))
        assertEquals("flac", type("mp3", id3(1), "fLaC"))
        // ADTS AAC behind a tag is no MP3: it keeps its name, as before.
        assertEquals("aac", type("aac", id3(20), 0xFF, 0xF1, 0x50))
        assertEquals("m4a", type("m4a", id3(20), 0xFF, 0xF1, 0x50))
    }

    @Test
    fun audiobooksAndOtherMp4FilesKeepTheirName() {
        // Not songs with a wrong name: Trim song and Edit tags refuse them by their name.
        val mp4 = bytes(0, 0, 0, 0x20, "ftypM4B ")
        for (named in listOf("m4b", "m4p", "m4r", "3gp", "3g2", "m4v", "mov")) {
            assertEquals(named, type(named, mp4))
        }
    }

    @Test
    fun unclearBytesKeepTheName() {
        // ADTS AAC also starts with 12 set bits, but its layer bits are 00.
        assertEquals("aac", type("aac", 0xFF, 0xF1, 0x50))
        assertEquals("wma", type("wma", 0x30, 0x26, 0xB2))
        assertEquals("mp3", SongFileType.extensionOf("mp3", ByteArrayInputStream(ByteArray(3))))
        assertEquals("mp3", SongFileType.extensionOf("mp3", ByteArrayInputStream(ByteArray(0))))
        // A tag that says it is longer than the file, or nothing clear after a tag.
        assertEquals("m4a", SongFileType.extensionOf("m4a", ByteArrayInputStream(id3(5000).copyOf(100))))
        assertEquals("m4a", type("m4a", id3(20)))
    }
}
