package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.songfile.MadeUpCodecs
import dev.musicplayer.music_player.songfile.SongFileKind
import dev.musicplayer.music_player.songfile.SongHeader
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.trim.CutLength
import dev.musicplayer.music_player.trim.SongCutter
import dev.musicplayer.music_player.trim.TrimFileTypes
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.ByteArrayInputStream

/** What each part of the app that changes or makes song files says to each file type. */
class SongTypeAnswersTest {
    private val mp4Cutter = SongCutter { _, _, _ -> CutLength(0, 0) }

    private val extensions =
        listOf("mp3", "m4a", "mp4", "flac", "ogg", "oga", "opus", "wav", "m4b", "3gp", "aac", "wma", "aiff", "")

    @Test
    fun `which types Trim song cuts, and with what`() {
        val cutters = mapOf(
            "mp3" to "Mp3Cutter", "m4a" to "MP4", "mp4" to "MP4", "flac" to "FlacCutter",
            "ogg" to "OggCutter", "oga" to "OggCutter", "opus" to "OggCutter", "wav" to "WavCutter",
        )
        assertEquals(
            extensions.associateWith { cutters[it] },
            extensions.associateWith { extension ->
                TrimFileTypes.cutterFor(extension, mp4Cutter)?.let { if (it === mp4Cutter) "MP4" else it.javaClass.simpleName }
            },
        )
    }

    @Test
    fun `what Trim song looks at before it says yes`() {
        val looks = mapOf(
            "mp3" to "nothing", "wav" to "nothing", "m4a" to "AAC only", "mp4" to "AAC only",
            "flac" to "the cutter", "ogg" to "the cutter", "oga" to "the cutter", "opus" to "the cutter",
        )
        for (answer in listOf(true, false)) {
            for (extension in extensions) {
                var look = "nothing"
                val isSupported = TrimFileTypes.isSupported(
                    extension,
                    { look = "AAC only"; answer },
                    { look = "the cutter"; answer },
                )
                assertEquals(extension, looks[extension] ?: "nothing", look)
                assertEquals(extension, extension in looks && (look == "nothing" || answer), isSupported)
            }
        }
    }

    @Test
    fun `which types Edit tags writes`() {
        val writable = listOf("mp3", "m4a", "mp4", "flac", "ogg", "oga", "opus")
        assertEquals(writable, extensions.filter { TagFileRules.isSupportedFileType("song.$it") })
        assertEquals(listOf("m4a", "mp4"), extensions.filter { TagFileRules.isMp4("song.$it") })
        assertEquals(listOf("mp3"), extensions.filter { TagFileRules.isMp3("song.$it") })
    }

    @Test
    fun `the ending of a file name`() {
        val endings = mapOf("A.B.MP3" to "mp3", "a.Opus" to "opus", "noext" to "", "a." to "", ".flac" to "flac")
        assertEquals(endings, endings.mapValues { TrimFileTypes.extensionOf(it.key) })
        assertEquals(endings, endings.mapValues { TagFileRules.extensionOf(it.key) })
    }

    @Test
    fun `a name that fits what the file holds stays, another one is put right`() {
        val heads = mapOf(
            "mp3" to "\u00FF\u00FB\u0090", "m4a" to "\u0000\u0000\u0000\u0020ftypisom", "flac" to "fLaC",
            "ogg" to "OggS", "wav" to "RIFF\u0000\u0000\u0000\u0000WAVE",
        )
        val fittingNames = mapOf(
            "mp3" to listOf("mp3"), "m4a" to listOf("m4a", "mp4", "m4b", "3gp"), "flac" to listOf("flac"),
            "ogg" to listOf("ogg", "oga", "opus"), "wav" to listOf("wav"),
        )
        for ((held, head) in heads) {
            val bytes = head.toByteArray(Charsets.ISO_8859_1) + ByteArray(SongFileType.HEAD_BYTES)
            for (named in extensions) {
                val expected = if (named in fittingNames.getValue(held)) named else held
                assertEquals("$held named $named", expected, SongFileType.extensionOf(named, ByteArrayInputStream(bytes)))
            }
        }
    }

    /** The type comes from the file's bytes without its name, so it is never "mp4", "oga" or "opus". */
    @Test
    fun `what a song becomes as a new file`() {
        fun kindOf(type: String, trackMimeType: String) =
            SongFileKind.of(SongHeader(type, trackMimeType, 44_100, 2, lengthUs = null), MadeUpCodecs(), sdkInt = 34)
        val aac = "audio/mp4a-latm"
        val opus = "audio/opus"
        assertEquals(
            listOf(SongFileKind.MP3, SongFileKind.FLAC, SongFileKind.WAV, SongFileKind.M4A, SongFileKind.OPUS),
            listOf("mp3" to "", "flac" to "", "wav" to "", "m4a" to aac, "ogg" to opus).map { (type, mime) -> kindOf(type, mime) },
        )
        for (type in listOf("m4b", "3gp", "aac", "wma", "aiff", "")) {
            for (mime in listOf(aac, opus, "")) assertEquals("$type $mime", null, kindOf(type, mime))
        }
    }
}
