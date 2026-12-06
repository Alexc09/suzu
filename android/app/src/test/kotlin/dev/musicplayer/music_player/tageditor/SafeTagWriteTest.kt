package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException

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
    private var freeBytes = Long.MAX_VALUE

    @Before
    fun setUp() {
        store = FakeSongFileStore(original)
        writer = FakeTagWriter()
    }

    private fun procedure() = SafeTagWrite(store, writer, File(temp.root, "work"), File(temp.root, "rescue")) { freeBytes }

    private fun write(edits: Map<String, List<String>> = mapOf("TITLE" to listOf("New"))) =
        procedure().write(ID, edits)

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
    fun whenPuttingBackFailsTooTheOldFileIsKeptInTheRescueFolder() {
        store.failNextOverwriteHalfway = true
        store.failAllOverwritesAfterFirst = true
        assertEquals(TagFileProblem.RESTORE_FAILED, write())
        assertArrayEquals(original, File(File(temp.root, "rescue"), "song.mp3").readBytes())
    }

    private class FakeSongFileStore(var bytes: ByteArray) : SongFileStore {
        var displayName = "song.mp3"
        var isWritable = true
        var isPresent = true
        var denyWrite = false
        var failNextOverwriteHalfway = false
        var failAllOverwritesAfterFirst = false
        var overwriteCount = 0

        override fun find(mediaStoreId: Long) =
            if (isPresent) SongFileInfo(mediaStoreId, displayName, "/music/$displayName", bytes.size.toLong()) else null

        override fun isStorageWritable(song: SongFileInfo) = isWritable

        override fun copyInto(song: SongFileInfo, target: File) = target.writeBytes(bytes)

        override fun overwrite(song: SongFileInfo, source: File): Long {
            if (denyWrite) throw SecurityException("no grant")
            overwriteCount++
            if (failAllOverwritesAfterFirst && overwriteCount > 1) throw IOException("storage gone")
            val incoming = source.readBytes()
            if (failNextOverwriteHalfway) {
                failNextOverwriteHalfway = false
                bytes = incoming.copyOf(incoming.size / 2) // truncated, as a failed "rwt" write leaves it
                throw IOException("write failed")
            }
            bytes = incoming
            return bytes.size.toLong()
        }
    }

    /** "Tags" are KEY=value lines up to the first line without '='; the rest is the audio. */
    private class FakeTagWriter : TagWriter {
        var refuseWrite = false
        var dropOtherKeys = false

        override fun read(file: File): FileTagSnapshot? {
            val text = String(file.readBytes(), Charsets.ISO_8859_1)
            val lines = text.split('\n')
            val tags = lines.takeWhile { '=' in it }
            val properties = tags.associate { it.substringBefore('=') to listOf(it.substringAfter('=')) }
            val audioLength = text.length - tags.sumOf { it.length + 1 }
            return FileTagSnapshot(properties, audioLength, 0)
        }

        override fun write(file: File, properties: Map<String, List<String>>): Boolean {
            if (refuseWrite) return false
            val text = String(file.readBytes(), Charsets.ISO_8859_1)
            val tags = text.split('\n').takeWhile { '=' in it }
            val audio = text.substring(tags.sumOf { it.length + 1 })
            val kept = if (dropOtherKeys) properties.filterKeys { it == "ARTIST" } else properties
            val header = kept.entries.joinToString("") { "${it.key}=${it.value.first()}\n" }
            file.writeBytes((header + audio).toByteArray(Charsets.ISO_8859_1))
            return true
        }
    }

    private companion object {
        const val ID = 7L
    }
}
