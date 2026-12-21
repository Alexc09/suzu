package dev.musicplayer.music_player.songwrite

import org.junit.Assert.assertEquals
import org.junit.Test

class SongFileTypeTest {
    private fun head(vararg parts: Any): ByteArray = parts.fold(ByteArray(0)) { bytes, part ->
        bytes + when (part) {
            is String -> part.toByteArray(Charsets.ISO_8859_1)
            is Int -> byteArrayOf(part.toByte())
            else -> error("bad part")
        }
    } + ByteArray(SongFileType.HEAD_BYTES)

    @Test
    fun theFirstBytesSayWhatTheFileHolds() {
        val mp4 = head(0, 0, 0, 0x20, "ftypisom")
        assertEquals("m4a", SongFileType.extensionOf("mp3", mp4))
        assertEquals("mp4", SongFileType.extensionOf("mp4", mp4))
        assertEquals("flac", SongFileType.extensionOf("mp3", head("fLaC")))
        assertEquals("ogg", SongFileType.extensionOf("mp3", head("OggS")))
        assertEquals("opus", SongFileType.extensionOf("opus", head("OggS")))
        assertEquals("wav", SongFileType.extensionOf("mp3", head("RIFF", 0, 0, 0, 0, "WAVE")))
        assertEquals("mp3", SongFileType.extensionOf("m4a", head("ID3")))
        assertEquals("mp3", SongFileType.extensionOf("m4a", head(0xFF, 0xFB, 0x90)))
    }

    @Test
    fun unclearBytesKeepTheName() {
        // ADTS AAC also starts with 12 set bits, but its layer bits are 00.
        assertEquals("aac", SongFileType.extensionOf("aac", head(0xFF, 0xF1, 0x50)))
        assertEquals("wma", SongFileType.extensionOf("wma", head(0x30, 0x26, 0xB2)))
        assertEquals("mp3", SongFileType.extensionOf("mp3", ByteArray(3)))
        assertEquals("mp3", SongFileType.extensionOf("mp3", ByteArray(0)))
    }
}
