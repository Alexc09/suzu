package dev.musicplayer.music_player.lyrics

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayInputStream

class LyricsTextTest {
    private val lrc = "[00:01.00]made up 歌"

    @Test
    fun utf8WithAndWithoutByteOrderMark() {
        assertEquals(lrc, LyricsText.decodeFile(lrc.toByteArray(Charsets.UTF_8)))
        val bom = byteArrayOf(0xEF.toByte(), 0xBB.toByte(), 0xBF.toByte())
        assertEquals(lrc, LyricsText.decodeFile(bom + lrc.toByteArray(Charsets.UTF_8)))
    }

    @Test
    fun utf16BothByteOrders() {
        val le = byteArrayOf(0xFF.toByte(), 0xFE.toByte()) + lrc.toByteArray(Charsets.UTF_16LE)
        val be = byteArrayOf(0xFE.toByte(), 0xFF.toByte()) + lrc.toByteArray(Charsets.UTF_16BE)
        assertEquals(lrc, LyricsText.decodeFile(le))
        assertEquals(lrc, LyricsText.decodeFile(be))
    }

    @Test
    fun emptyOrBlankFileHasNoText() {
        assertNull(LyricsText.decodeFile(byteArrayOf()))
        assertNull(LyricsText.decodeFile(" \r\n".toByteArray()))
        assertNull(LyricsText.decodeFile(byteArrayOf(0xEF.toByte(), 0xBB.toByte(), 0xBF.toByte())))
    }

    @Test
    fun readCappedKeepsFilesUpToTheCapAndSkipsBiggerOnes() {
        val cap = 20_000 // above the read chunk, so several reads are needed
        val atCap = ByteArray(cap) { 'a'.code.toByte() }
        assertArrayEquals(atCap, LyricsText.readCapped(ByteArrayInputStream(atCap), cap))
        assertNull(LyricsText.readCapped(ByteArrayInputStream(atCap + 'b'.code.toByte()), cap))
    }

    @Test
    fun aLyricsFileIsTextUpToTheCap() {
        assertTrue(LyricsText.isText(lrc.toByteArray()))
        assertTrue(LyricsText.isText(byteArrayOf(0xFF.toByte(), 0xFE.toByte()) + lrc.toByteArray(Charsets.UTF_16LE)))
        assertTrue("Another encoding", LyricsText.isText("[00:01.00]歌".toByteArray(charset("Shift_JIS"))))
        val largest = ByteArray(LyricsText.MAX_LYRICS_BYTES) { 'a'.code.toByte() }
        assertTrue(LyricsText.isText(largest))
        assertFalse(LyricsText.isText(largest + 'a'.code.toByte()))
        assertFalse(LyricsText.isText(ByteArray(0)))
        assertFalse(LyricsText.isText(" \r\n".toByteArray()))
        assertFalse(LyricsText.isText("[00:01.00]a\u0000b".toByteArray()))
    }
}
