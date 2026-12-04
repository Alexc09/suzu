package dev.musicplayer.music_player.system

import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import android.webkit.MimeTypeMap

/** The created file's type must match its extension, or the provider appends another one. */
@RunWith(RobolectricTestRunner::class)
class ExportMimeTypeTest {
    @Test
    fun typeComesFromTheExtension() {
        shadowOf(MimeTypeMap.getSingleton()).apply {
            addExtensionMimeTypeMapping("m3u", "audio/x-mpegurl")
            addExtensionMimeTypeMapping("txt", "text/plain")
        }
        assertEquals("audio/x-mpegurl", ExportFolderWriter.mimeTypeOf("Mix.M3U"))
        assertEquals("text/plain", ExportFolderWriter.mimeTypeOf("notes.txt"))
    }

    @Test
    fun unknownExtensionsKeepTheNameAsIs() {
        assertEquals("application/octet-stream", ExportFolderWriter.mimeTypeOf("tags.musiclora"))
        assertEquals("application/octet-stream", ExportFolderWriter.mimeTypeOf("README"))
    }
}
