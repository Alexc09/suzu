package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongFileTagPart.PICTURES
import dev.musicplayer.music_player.songfile.SongFileTagPart.TEXTS
import dev.musicplayer.music_player.songfile.SongFileTagPart.TITLE
import dev.musicplayer.music_player.tageditor.AndroidAudioReader
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.TagWriter
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException
import java.lang.ref.WeakReference

/** The steps with a faked TagLib. What the real one does with each type only a phone shows. */
class SongFileTagsTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val audio = ByteArray(5000) { it.toByte() }
    private val cover = CoverPicture(byteArrayOf(1, 2, 3), "image/png")
    private lateinit var song: File
    private lateinit var workFolder: File
    private val writer = FakeWriter()
    private val source = FakeSource()
    private var freeBytes = Long.MAX_VALUE
    private var lengthOnAndroidMs: (File) -> Long? = { LENGTH_MS }

    @Before
    fun setUp() {
        // As the app's own copy is named: without an ending.
        song = temp.newFile("0f8c-made-up-id").apply { writeBytes(audio) }
        workFolder = File(temp.root, "work")
    }

    private fun copyTags(fileName: String = "New name.mp3") =
        SongFileTags(writer, AndroidAudioReader { lengthOnAndroidMs(it) }, workFolder) { freeBytes }
            .copyTo(song, fileName, source, SoundChange(1.25, isPitchChanged = false), LENGTH_MS)

    private fun assertSongIsUntouched() {
        assertArrayEquals(audio, song.readBytes())
        assertFalse(workFolder.exists())
    }

    private fun assertSongHasTags() {
        assertArrayEquals(TAGGED + audio, song.readBytes())
        assertFalse(workFolder.exists())
    }

    @Test
    fun copiesTextsAndPicturesWithTheFileNameAsTitle() {
        assertEquals(SongFileTagResult(isPlayable = true), copyTags("Song 1.5 (faster).flac"))
        assertSongHasTags()
        assertEquals(mapOf("TITLE" to listOf("Song 1.5 (faster)"), "ARTIST" to listOf("Ann", "Bob")), writer.texts)
        assertArrayEquals(cover.data, writer.pictures.single().data)
    }

    @Test
    fun tagLibGetsANameWithTheEndingOfTheNewFile() {
        for (ending in listOf("mp3", "m4a", "flac", "ogg", "opus")) {
            copyTags("New name.$ending")
            assertEquals("work.$ending", writer.writtenNames.last())
        }
    }

    @Test
    fun aSourceWithoutTagsGivesOnlyATitle() {
        source.texts = emptyMap()
        source.pictures = { emptyList() }
        assertEquals(SongFileTagResult(isPlayable = true), copyTags("New name.m4a"))
        assertEquals(mapOf("TITLE" to listOf("New name")), writer.texts)
        assertNull("An empty list harms an M4A", writer.askedPictures)
    }

    @Test
    fun aSourceThatCantBeReadStillGivesATitle() {
        source.texts = null
        source.pictures = { null }
        assertEquals(setOf(TEXTS, PICTURES), copyTags().missing)
        assertEquals(mapOf("TITLE" to listOf("New name")), writer.texts)
        assertSongHasTags()
    }

    @Test
    fun aWavGetsNoTagsAndNoError() {
        assertEquals(SongFileTagResult(isPlayable = true, isTypeWithoutTags = true), copyTags("New name.wav"))
        assertEquals(emptyList<String>(), writer.writtenNames)
        assertSongIsUntouched()
    }

    @Test
    fun picturesThatStopAndroidReadingTheFileAreLeftOut() {
        lengthOnAndroidMs = { file -> if (file != song && writer.pictures.isNotEmpty()) null else LENGTH_MS }
        assertEquals(setOf(PICTURES), copyTags().missing)
        assertEquals(setOf("TITLE", "ARTIST"), writer.texts.keys)
        assertSongHasTags()
    }

    @Test
    fun aPictureThatTheTypeCantHoldIsReported() {
        // TagLib leaves a picture over 16 MB out of a FLAC without saying so.
        writer.keepsPicture = { it.data.size < 10 }
        source.pictures = { listOf(cover, CoverPicture(ByteArray(20), "image/png")) }
        assertEquals(setOf(PICTURES), copyTags("New name.flac").missing)
        assertEquals(1, writer.pictures.size)
        assertSongHasTags()
    }

    @Test
    fun picturesLargerThanTheMemoryDontLoseTheTexts() {
        source.pictures = { throw OutOfMemoryError("made up") }
        assertEquals(setOf(PICTURES), copyTags().missing)
        assertEquals(setOf("TITLE", "ARTIST"), writer.texts.keys)
    }

    @Test
    fun theBytesOfALargePictureAreFreeBeforeReadingBack() {
        var bytes: WeakReference<ByteArray>? = null
        source.pictures = {
            val large = ByteArray(20 * 1024 * 1024)
            bytes = WeakReference(large)
            listOf(CoverPicture(large, "image/png"))
        }
        writer.keepsPicture = { false }
        var isStillHeld: Boolean? = null
        writer.onRead = {
            repeat(20) { if (bytes!!.get() != null) { System.gc(); Thread.sleep(20) } }
            isStillHeld = bytes!!.get() != null
        }
        copyTags()
        assertEquals(false, isStillHeld)
    }

    @Test
    fun aTitleThatIsNotKeptIsLeftOutSoThatTheFileNameShows() {
        writer.keepsText = { key -> key != "TITLE" }
        assertEquals(setOf(TITLE), copyTags().missing)
        assertEquals(setOf("ARTIST"), writer.texts.keys)
        assertEquals(1, writer.pictures.size)
    }

    @Test
    fun aTextThatStopsTheFileLeavesTheTitle() {
        lengthOnAndroidMs = { file -> if (file != song && "ARTIST" in writer.texts) null else LENGTH_MS }
        assertEquals(setOf(TEXTS, PICTURES), copyTags().missing)
        assertEquals(setOf("TITLE"), writer.texts.keys)
        assertSongHasTags()
    }

    @Test
    fun aChangedTextIsNamedButNotMissing() {
        writer.keepsText = { key -> key != "ARTIST" }
        assertEquals(SongFileTagResult(isPlayable = true, changedTexts = setOf("ARTIST")), copyTags())
    }

    @Test
    fun whateverGoesWrongTheSongStaysAsItWas() {
        val everything = SongFileTagResult(isPlayable = true, missing = setOf(TITLE, TEXTS, PICTURES))
        val problems = mapOf<String, () -> Unit>(
            "TagLib refuses" to { writer.onWrite = { false } },
            "the write fails halfway" to { writer.onWrite = { it.writeBytes(byteArrayOf(9)); throw IOException("full") } },
            "TagLib can't read it back" to { writer.isReadable = false },
            "Android finds another length" to { lengthOnAndroidMs = { if (it == song) LENGTH_MS else LENGTH_MS + 251 } },
            "no room" to { freeBytes = 1000 },
        )
        for ((problem, begin) in problems) {
            writer.reset()
            lengthOnAndroidMs = { LENGTH_MS }
            begin()
            assertEquals(problem, everything, copyTags())
            assertSongIsUntouched()
        }
    }

    @Test
    fun aFileOfTheWrongLengthIsNotTagged() {
        lengthOnAndroidMs = { LENGTH_MS - 251 }
        val result = copyTags()
        assertFalse(result.isPlayable)
        assertEquals(emptyList<String>(), writer.writtenNames)
        assertSongIsUntouched()
        assertFalse(copyTags("New name.wav").isPlayable)
    }

    @Test
    fun aLengthWithinTheToleranceIsFine() {
        lengthOnAndroidMs = { LENGTH_MS - 250 }
        assertTrue(copyTags().isPlayable)
        assertSongHasTags()
    }

    @Test
    fun aCopyLeftByAClosedAppIsCleared() {
        workFolder.mkdirs()
        val left = File(workFolder, "work.flac").apply { writeBytes(audio) }
        copyTags()
        assertFalse(left.exists())
    }

    private inner class FakeSource : SourceTags {
        var texts: Map<String, List<String>>? = mapOf("TITLE" to listOf("Old"), "ARTIST" to listOf("Ann", "Bob"), "BPM" to listOf("120"))
        var pictures: () -> List<CoverPicture>? = { listOf(cover) }

        override fun texts() = texts
        override fun pictures() = pictures.invoke()
    }

    /** Puts [TAGGED] before the audio, and remembers the tags. */
    private class FakeWriter : TagWriter {
        val writtenNames = mutableListOf<String>()
        var texts: Map<String, List<String>> = emptyMap()
        var askedPictures: List<CoverPicture>? = null
        var pictures: List<CoverPicture> = emptyList()
        var keepsText: (String) -> Boolean = { true }
        var keepsPicture: (CoverPicture) -> Boolean = { true }
        var onWrite: (File) -> Boolean = { true }
        var onRead: () -> Unit = {}
        var isReadable = true

        fun reset() {
            onWrite = { true }
            isReadable = true
        }

        override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
            writtenNames += file.name
            if (!onWrite(file)) return false
            file.writeBytes(TAGGED + file.readBytes())
            texts = properties
            // Kept only when small: the real one keeps nothing.
            askedPictures = pictures?.filter(keepsPicture)
            this.pictures = askedPictures.orEmpty()
            return true
        }

        override fun read(file: File): FileTagSnapshot? {
            onRead()
            return if (isReadable) FileTagSnapshot(texts.mapValues { if (keepsText(it.key)) it.value else listOf("") }, 0, pictures) else null
        }
    }

    private companion object {
        const val LENGTH_MS = 2000L
        val TAGGED = "made-up tag".toByteArray()
    }
}
