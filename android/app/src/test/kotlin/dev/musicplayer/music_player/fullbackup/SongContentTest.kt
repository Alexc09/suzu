package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.songwrite.SongFormat
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class SongContentTest {
    private fun startsLikeSong(bytes: ByteArray) = SongContent.startsLikeSong(bytes.inputStream())
    private fun text(start: String) = start.toByteArray(Charsets.ISO_8859_1) + ByteArray(200)

    @Test
    fun `every type that the app makes may come back`() {
        for (ending in SongFormat.entries.flatMap { it.extensions }) assertNotNull(ending, SongContent.mimeTypeOf("a.$ending"))
        assertEquals("audio/mpeg", SongContent.mimeTypeOf("A.MP3"))
        for (name in listOf("a.apk", "a.mp3.exe", "a.html", "a.m3u", "a.lrc", "mp3", "a.")) assertNull(name, SongContent.mimeTypeOf(name))
    }

    @Test
    fun `the first bytes of songs and of other files`() {
        val songs = listOf("ID3\u0003", "fLaC", "OggS", "\u0000\u0000\u0000\u0020ftypM4A ", "RIFF....WAVEfmt ", "\u00FF\u00FB\u0090\u0064", "\u00FF\u00F1\u0050")
        for (start in songs) assertTrue(start, startsLikeSong(text(start)))
        val others = listOf("PK\u0003\u0004", "\u007FELF", "<html>", "RIFF....AVI ", "", "MZ")
        for (start in others) assertFalse(start, startsLikeSong(text(start)))
        assertFalse(startsLikeSong(ByteArray(0)))
    }

    @Test
    fun `an MP3 with other bytes in front is a song`() {
        // MPEG-1 layer 3, 128 kbit/s at 44.1 kHz: 417 bytes a frame.
        val frame = byteArrayOf(-1, -5, 0x90.toByte(), 0x64) + ByteArray(413)
        assertTrue(startsLikeSong(ByteArray(3_000) + frame + frame + frame))
        assertFalse(startsLikeSong(ByteArray(3_000) + frame + ByteArray(1_000)))
    }
}
