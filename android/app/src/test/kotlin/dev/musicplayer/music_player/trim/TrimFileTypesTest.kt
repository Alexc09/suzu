package dev.musicplayer.music_player.trim

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TrimFileTypesTest {
    private val mp4 = SongCutter { _, _, _ -> CutLength(0, 0) }

    @Test
    fun flacAndOggDependOnTheFile() {
        for (extension in listOf("flac", "ogg", "oga", "opus")) {
            for (isCuttable in listOf(true, false)) {
                assertEquals(
                    isCuttable,
                    TrimFileTypes.isSupported(extension, { error("only for MP4") }, { isCuttable }),
                )
            }
        }
        assertTrue(TrimFileTypes.cutterFor("flac", mp4) is FlacCutter)
        assertTrue(TrimFileTypes.cutterFor("opus", mp4) is OggCutter)
    }

    @Test
    fun theOtherTypesAreAsBefore() {
        val supported = listOf("mp3", "wav", "m4a", "mp4", "wma", "aiff", "").filter { extension ->
            TrimFileTypes.isSupported(extension, { extension == "m4a" }, { error("not looked at") })
        }
        assertEquals(listOf("mp3", "wav", "m4a"), supported)
        assertEquals(mp4, TrimFileTypes.cutterFor("m4a", mp4))
        assertEquals(null, TrimFileTypes.cutterFor("wma", mp4))
    }
}
