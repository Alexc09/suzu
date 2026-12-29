package dev.musicplayer.music_player.fullbackup

import android.webkit.MimeTypeMap
import dev.musicplayer.music_player.songwrite.SongFormat
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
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
    fun `every ending that Android calls a sound is taken, but no list of songs`() {
        val androids = MimeTypeMap.getSingleton()
        for (ending in SOUND_ENDINGS) {
            assertTrue(ending, androids.getMimeTypeFromExtension(ending)!!.startsWith("audio/"))
            assertEquals(androids.getMimeTypeFromExtension(ending), SongContent.mimeTypeOf("a.$ending"))
        }
        for (list in listOf("m3u", "pls")) {
            assertTrue(list, androids.getMimeTypeFromExtension(list)!!.startsWith("audio/"))
            assertNull(list, SongContent.mimeTypeOf("a.$list"))
        }
        assertNull(SongContent.mimeTypeOf("a.webm"))
    }

    @Test
    fun `the name that Android gives a new song`() {
        assertEquals("a.mp4.m4a", SongContent.nameOnPhone("a.mp4"))
        for (name in listOf("a.mp3", "A.MP3", "a.m4a", "a.flac", "a.ogg", "a.opus", "a.wav", "a.txt", "a")) {
            assertEquals(name, SongContent.nameOnPhone(name))
        }
    }

    @Test
    fun `only what is clearly something else is refused by its first bytes`() {
        for (start in SOUND_STARTS) assertTrue(start, startsLikeSong(text(start)))
        for (start in OTHER_STARTS) assertFalse(start, startsLikeSong(text(start)))
        assertFalse("tar", startsLikeSong(ByteArray(257) + text("ustar")))
        assertFalse("empty", startsLikeSong(ByteArray(0)))
        assertTrue("one byte", startsLikeSong(ByteArray(1)))
    }
}
