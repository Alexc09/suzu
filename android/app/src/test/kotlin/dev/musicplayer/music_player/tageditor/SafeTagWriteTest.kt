package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem
import dev.musicplayer.music_player.songwrite.FakeRescuedSongs
import dev.musicplayer.music_player.songwrite.FakeSongFileStore
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongFileUsers
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.FileNotFoundException
import java.lang.ref.WeakReference
import java.util.Base64

/**
 * The safe-write procedure with fake files: the song file is a byte array and the "tags" are a
 * text header the fake writer edits. Every failure must leave the song's bytes as they were.
 */
class SafeTagWriteTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val original = "TITLE=Old\n".toByteArray() + ByteArray(64) { it.toByte() }
    private lateinit var store: FakeSongFileStore
    private lateinit var writer: FakeTagWriter
    private val rescued = FakeRescuedSongs()
    private var freeBytes = Long.MAX_VALUE

    // Android's media reader: the original and work copies read as 2-second songs unless a test
    // changes what it sees in the written work copy.
    private var androidLengthOfBackupMs: Long? = 2000L
    private var androidLengthOfWorkMs: Long? = 2000L
    private val androidReader = AndroidAudioReader { file ->
        if (file.name.startsWith("work-")) androidLengthOfWorkMs else androidLengthOfBackupMs
    }

    /** The song's bytes when the player let go of its file, and when it went on. */
    private val player = object : SongFileUsers {
        val sawBytes = mutableListOf<ByteArray>()

        override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
            sawBytes += store.bytes
            return write().also { sawBytes += store.bytes }
        }
    }

    @Before
    fun setUp() {
        store = FakeSongFileStore(original, ID)
        writer = FakeTagWriter()
    }

    private fun procedure() = SafeTagWrite(
        store,
        writer,
        androidReader,
        SafeSongWrite(store, SongWriteNotes(File(temp.root, "notes")), rescued),
        File(temp.root, "work"),
        player,
    ) { freeBytes }

    private fun write(
        edits: Map<String, List<String>> = mapOf("TITLE" to listOf("New")),
        pictures: List<CoverPicture>? = null,
    ) = procedure().write(ID, edits, pictures).problem

    private fun picturesInSong(): List<CoverPicture> {
        val file = File(temp.root, "check.mp3").apply { writeBytes(store.bytes) }
        return writer.read(file)!!.pictures
    }

    @Test
    fun tagLibGetsACopyNamedByWhatTheFileHolds() {
        // TagLib picks the format by name: an MP3 named .m4a must be edited as an MP3.
        store.bytes = id3ThenFakeTag("\u00FF\u00FB\u0090") + original
        store.displayName = "song.m4a"
        assertNull(write())
        assertEquals(listOf("work-$ID.mp3"), writer.writtenNames)
        assertEquals("song.m4a", store.displayName)
    }

    @Test
    fun aFlacWithAnId3TagBeforeItIsEditedAsAFlac() {
        // Some rippers put an ID3 tag before a FLAC file's `fLaC`; its Vorbis comments are its tags.
        store.bytes = id3ThenFakeTag("fLaC") + original
        store.displayName = "song.flac"
        assertNull(write())
        assertEquals(listOf("work-$ID.flac"), writer.writtenNames)
    }

    /** An empty ID3v2 tag, then [next] as the first fake tag's key (the fake reads it as a tag line). */
    private fun id3ThenFakeTag(next: String): ByteArray =
        ("ID3\u0004" + "\u0000".repeat(6) + next + "=x\n").toByteArray(Charsets.ISO_8859_1)

    @Test
    fun thePlayerIsOffTheFileOnlyWhileItIsWrittenAndGoesOnWithAWholeOne() {
        assertNull(write())
        assertArrayEquals(original, player.sawBytes[0])
        assertTrue(String(player.sawBytes[1], Charsets.ISO_8859_1).startsWith("TITLE=New\n"))
        player.sawBytes.clear()
        // A write that breaks off: the old bytes are back before the player goes on.
        val before = store.bytes
        store.failNextOverwriteHalfway = true
        assertEquals(TagFileProblem.WRITE_FAILED, write(mapOf("TITLE" to listOf("Newer"))))
        assertArrayEquals(before, player.sawBytes.last())
        player.sawBytes.clear()
        // Nothing to write: the player is left alone.
        androidLengthOfWorkMs = null
        assertEquals(TagFileProblem.VERIFY_FAILED, write(mapOf("TITLE" to listOf("Newest"))))
        assertTrue(player.sawBytes.isEmpty())
    }

    @Test
    fun writesANewCoverByteForByteAndKeepsTheTags() {
        val cover = CoverPicture(byteArrayOf(1, 2, 3, 0, -1), "image/png")
        assertNull(write(emptyMap(), listOf(cover)))
        val pictures = picturesInSong()
        assertEquals(1, pictures.size)
        assertTrue(pictures.single().sameAs(cover))
        assertTrue(String(store.bytes, Charsets.ISO_8859_1).startsWith("TITLE=Old\n"))
    }

    @Test
    fun aWorkCopyThatGoesAwayIsAFailedWriteOfThisSongOnly() {
        // Android may empty the cache folder while many songs are saved.
        val vanishing = object : TagWriter {
            override fun read(file: File): FileTagSnapshot = throw FileNotFoundException(file.name)
            override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?) = true
        }
        val songWrite = SafeSongWrite(store, SongWriteNotes(File(temp.root, "notes")), rescued)
        val procedure = SafeTagWrite(store, vanishing, androidReader, songWrite, File(temp.root, "work")) { freeBytes }
        assertEquals(TagFileProblem.WRITE_FAILED, procedure.write(ID, mapOf("TITLE" to listOf("New"))).problem)
        assertArrayEquals(original, store.bytes)
        assertTrue(File(temp.root, "notes").list()!!.isEmpty())
    }

    @Test
    fun removingTheCoverLeavesNoPictureAndWritingTheOldOneBackRestoresIt() {
        val old = CoverPicture(byteArrayOf(9, 8, 7), "image/jpeg", "Front Cover", "front")
        assertNull(write(emptyMap(), listOf(old)))
        assertNull(write(emptyMap(), emptyList()))
        assertTrue(picturesInSong().isEmpty())
        assertNull(write(emptyMap(), listOf(old)))
        assertTrue(picturesInSong().single().sameAs(old))
    }

    /** An M4A by its first bytes, whatever its name says. */
    private fun useAnM4aNamed(name: String) {
        store.bytes = "\u0000\u0000\u0000\u0020ftypM4A =x\n".toByteArray(Charsets.ISO_8859_1) + original
        store.displayName = name
    }

    private fun picturesInM4a() =
        writer.read(File(temp.root, "check.m4a").apply { writeBytes(store.bytes) })!!.pictures

    @Test
    fun anM4aTakesANewCoverAnotherOneNoneAndTheOldOneBack() {
        for (name in listOf("song.m4a", "song.mp3")) {
            useAnM4aNamed(name)
            val first = CoverPicture(byteArrayOf(1, 2, 3), "image/png")
            assertNull(name, write(emptyMap(), listOf(first)))
            val inFile = picturesInM4a()
            assertArrayEquals(first.data, inFile.single().data)
            assertEquals("an M4A keeps no type", "", inFile.single().pictureType)

            assertNull(name, write(emptyMap(), listOf(CoverPicture(byteArrayOf(4), "image/jpeg"))))
            assertNull("Undo", write(emptyMap(), inFile))
            assertArrayEquals(first.data, picturesInM4a().single().data)
            assertNull("Remove the cover", write(emptyMap(), emptyList()))
            assertTrue(picturesInM4a().isEmpty())
            assertNull("Undo", write(emptyMap(), inFile))
            assertArrayEquals(first.data, picturesInM4a().single().data)
            assertEquals(setOf("work-$ID.m4a"), writer.writtenNames.toSet())
        }
    }

    @Test
    fun anM4aWhoseCoverIsDamagedIsLeftAsItWas() {
        useAnM4aNamed("song.m4a")
        val before = store.bytes
        writer.corruptPictures = true
        assertEquals(TagFileProblem.VERIFY_FAILED, write(emptyMap(), listOf(CoverPicture(byteArrayOf(1), "image/png"))))
        assertEquals(0, store.overwriteCount)
        assertArrayEquals(before, store.bytes)
    }

    @Test
    fun aCoverThatDoesNotReadBackLeavesTheSong() {
        writer.corruptPictures = true
        assertEquals(TagFileProblem.VERIFY_FAILED, write(emptyMap(), listOf(CoverPicture(byteArrayOf(1), "image/png"))))
        assertEquals(0, store.overwriteCount)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun aTagOnlyEditKeepsTheCover() {
        val cover = CoverPicture(byteArrayOf(5, 5), "image/jpeg")
        assertNull(write(emptyMap(), listOf(cover)))
        assertNull(write(mapOf("LYRICS" to listOf("Line one\nLine two"))))
        assertTrue(picturesInSong().single().sameAs(cover))
    }

    /** A song with [old] pictures that TagLib would read back with [new] ones. Counts the bytes of the old ones still held then. */
    private inner class PictureWriter(private val old: () -> List<ByteArray>, private val new: () -> List<ByteArray>) : TagWriter {
        private val oldBytes = mutableListOf<WeakReference<ByteArray>>()
        private var isWritten = false
        var oldBytesHeldAtTheCheck = -1

        override fun read(file: File): FileTagSnapshot {
            val data = if (isWritten) new() else old().onEach { oldBytes += WeakReference(it) }
            if (isWritten) {
                System.gc()
                oldBytesHeldAtTheCheck = oldBytes.sumOf { it.get()?.size ?: 0 }
            }
            return FileTagSnapshot(emptyMap(), 1000, data.map { CoverPicture(it, "image/jpeg") })
        }

        override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
            isWritten = true
            file.appendText("x")
            return true
        }

        fun save(): TagFileProblem? {
            val songWrite = SafeSongWrite(store, SongWriteNotes(File(temp.root, "notes")), rescued)
            return SafeTagWrite(store, this, androidReader, songWrite, File(temp.root, "work")) { freeBytes }.write(ID, emptyMap()).problem
        }
    }

    @Test
    fun theOldPicturesAreNotHeldWhileTheNewOnesAreRead() {
        val scans = { List(10) { number -> ByteArray(1_000_000) { (it + number).toByte() } } }
        val pictures = PictureWriter(scans, scans)
        assertNull(pictures.save())
        println("Tag save: ${pictures.oldBytesHeldAtTheCheck} bytes of old pictures held while the new ones are read")
        assertEquals(0, pictures.oldBytesHeldAtTheCheck)
    }

    @Test
    fun aTagOnlyEditThatChangesAByteOfAPictureLeavesTheSong() {
        val pictures = PictureWriter({ listOf(byteArrayOf(1, 2), byteArrayOf(3, 4)) }, { listOf(byteArrayOf(1, 2), byteArrayOf(3, 5)) })
        assertEquals(TagFileProblem.VERIFY_FAILED, pictures.save())
        assertEquals(0, store.overwriteCount)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun aWriteAfterWhichAndroidFindsNoAudioLeavesTheSong() {
        androidLengthOfWorkMs = null
        assertEquals(TagFileProblem.VERIFY_FAILED, write(emptyMap(), emptyList()))
        assertEquals(0, store.overwriteCount)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun aWriteThatChangesTheLengthAndroidReadsLeavesTheSong() {
        androidLengthOfWorkMs = 2000L + TagFileRules.ANDROID_LENGTH_TOLERANCE_MS + 1
        assertEquals(TagFileProblem.VERIFY_FAILED, write())
        assertArrayEquals(original, store.bytes)
        androidLengthOfWorkMs = 2000L + TagFileRules.ANDROID_LENGTH_TOLERANCE_MS
        assertNull(write())
    }

    @Test
    fun aSongAndroidCouldNotReadBeforeCanStillBeSaved() {
        androidLengthOfBackupMs = null
        androidLengthOfWorkMs = null
        assertNull(write())
    }

    @Test
    fun savesAndLeavesNoTemporaryFiles() {
        assertNull(write())
        assertTrue(String(store.bytes).startsWith("TITLE=New\n"))
        assertEquals(original.size - 3 + 3, store.bytes.size)
        assertTrue(File(temp.root, "work").listFiles()!!.isEmpty())
    }

    @Test
    fun refusesUpFrontWithoutTouchingTheFile() {
        store.displayName = "song.wav"
        assertEquals(TagFileProblem.UNSUPPORTED_FILE_TYPE, write())
        store.displayName = "song.mp3"
        store.isWritable = false
        assertEquals(TagFileProblem.STORAGE_NOT_WRITABLE, write())
        store.isWritable = true
        freeBytes = original.size * 2L - 1
        assertEquals(TagFileProblem.NOT_ENOUGH_SPACE, write())
        assertEquals(0, store.overwriteCount)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun missingSongIsFileNotFound() {
        store.isPresent = false
        assertEquals(TagFileProblem.FILE_NOT_FOUND, write())
    }

    @Test
    fun aRefusedOrBadWriteNeverTouchesTheSong() {
        writer.refuseWrite = true
        assertEquals(TagFileProblem.WRITE_FAILED, write())
        writer.refuseWrite = false
        writer.dropOtherKeys = true
        assertEquals(TagFileProblem.VERIFY_FAILED, write(mapOf("ARTIST" to listOf("Someone"))))
        assertEquals(0, store.overwriteCount)
        assertArrayEquals(original, store.bytes)
    }

    /** A song with [before]'s tags that TagLib would write as [after]. */
    private fun problemWhenReadBackAs(after: Map<String, List<String>>, before: Map<String, List<String>>, edits: Map<String, List<String>>): TagFileProblem? {
        val scripted = object : TagWriter {
            private var isWritten = false
            override fun read(file: File) = FileTagSnapshot(if (isWritten) after else before, 1000, emptyList())
            override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
                isWritten = true
                file.appendText("x")
                return true
            }
        }
        val songWrite = SafeSongWrite(store, SongWriteNotes(File(temp.root, "notes")), rescued)
        return SafeTagWrite(store, scripted, androidReader, songWrite, File(temp.root, "work")) { freeBytes }.write(ID, edits).problem
    }

    @Test
    fun aGenreOrAnotherTagThatIsNotAsItShouldBeLeavesTheSong() {
        val rock = mapOf("GENRE" to listOf("Rock"))
        assertEquals(TagFileProblem.VERIFY_FAILED, problemWhenReadBackAs(rock, rock, mapOf("GENRE" to listOf("80"))))
        val twoComments = mapOf("TITLE" to listOf("Old"), "COMMENT" to listOf("a", "b"))
        val oneComment = mapOf("TITLE" to listOf("New"), "COMMENT" to listOf("a"))
        assertEquals(TagFileProblem.VERIFY_FAILED, problemWhenReadBackAs(oneComment, twoComments, mapOf("TITLE" to listOf("New"))))
        assertArrayEquals(original, store.bytes)
        assertNull(problemWhenReadBackAs(mapOf("GENRE" to listOf("Folk")), rock, mapOf("GENRE" to listOf("80"))))
    }

    @Test
    fun aFailedWriteBackPutsTheOldBytesBack() {
        store.failNextOverwriteHalfway = true
        assertEquals(TagFileProblem.WRITE_FAILED, write())
        assertArrayEquals(original, store.bytes)
        assertTrue(File(temp.root, "work").listFiles()!!.isEmpty())
    }

    @Test
    fun noWriteAccessLeavesTheSong() {
        store.denyWrite = true
        assertEquals(TagFileProblem.ACCESS_DENIED, write())
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun whenPuttingBackFailsTooTheOldFileIsRescued() {
        store.failNextOverwriteHalfway = true
        store.failAllOverwritesAfterFirst = true
        val outcome = procedure().write(ID, mapOf("TITLE" to listOf("New")))
        assertEquals(TagFileProblem.RESTORE_FAILED, outcome.problem)
        assertEquals("Music/Rescued songs/song.mp3", outcome.rescuedPath)
        assertArrayEquals(original, rescued.songs["song.mp3"])
    }

    /**
     * "Tags" are KEY=value lines up to the first line without '='; the rest is the audio. A value
     * with line breaks (lyrics) is "b64:" + Base64. Pictures are PICTURE=type|mime|Base64 description|Base64 data lines.
     */
    private class FakeTagWriter : TagWriter {
        var refuseWrite = false
        var dropOtherKeys = false
        var corruptPictures = false
        val writtenNames = mutableListOf<String>()
        private val decoder = Base64.getDecoder()
        private val encoder = Base64.getEncoder()

        private fun headerOf(text: String) = text.split('\n').takeWhile { '=' in it }

        private fun decode(value: String) =
            if (value.startsWith("b64:")) String(decoder.decode(value.removePrefix("b64:")), Charsets.UTF_8) else value

        private fun encode(value: String) =
            if ('\n' in value) "b64:" + encoder.encodeToString(value.toByteArray(Charsets.UTF_8)) else value

        override fun read(file: File): FileTagSnapshot? {
            val text = String(file.readBytes(), Charsets.ISO_8859_1)
            val tags = headerOf(text)
            val (pictureLines, propertyLines) = tags.partition { it.startsWith("PICTURE=") }
            val properties = propertyLines.associate {
                it.substringBefore('=') to listOf(decode(it.substringAfter('=')))
            }
            val pictures = pictureLines.map {
                val (type, mime, description, data) = it.substringAfter('=').split('|')
                CoverPicture(decoder.decode(data), mime, type, String(decoder.decode(description), Charsets.UTF_8))
            }
            val audioLength = text.length - tags.sumOf { it.length + 1 }
            return FileTagSnapshot(properties, audioLength, pictures)
        }

        /** As TagLib does: an M4A has a number for these images, and nothing else about a picture. */
        private fun asInAnM4a(cover: CoverPicture): CoverPicture {
            val isNamed = cover.mimeType in setOf("image/jpeg", "image/png", "image/gif", "image/bmp")
            return CoverPicture(cover.data, if (isNamed) cover.mimeType else "image/", pictureType = "", description = "")
        }

        override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
            if (refuseWrite) return false
            writtenNames += file.name
            val text = String(file.readBytes(), Charsets.ISO_8859_1)
            val tags = headerOf(text)
            val audio = text.substring(tags.sumOf { it.length + 1 })
            val kept = if (dropOtherKeys) properties.filterKeys { it == "ARTIST" } else properties
            val propertyLines = kept.entries.map {
                "${it.key}=${encode(it.value.first())}"
            }
            val pictureLines = pictures?.map(if (file.extension == "m4a") ::asInAnM4a else { cover -> cover })?.map {
                val data = if (corruptPictures) it.data + 0 else it.data
                val description = encoder.encodeToString(it.description.toByteArray(Charsets.UTF_8))
                "PICTURE=${it.pictureType}|${it.mimeType}|$description|${encoder.encodeToString(data)}"
            } ?: tags.filter { it.startsWith("PICTURE=") }
            val header = (propertyLines + pictureLines).joinToString("") { "$it\n" }
            file.writeBytes((header + audio).toByteArray(Charsets.ISO_8859_1))
            return true
        }
    }

    private companion object {
        const val ID = 7L
    }
}
