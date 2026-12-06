package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.bridge.TrimProblem
import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException

/**
 * The write-then-verify procedure with fake files (the song is a byte array) and a real MP3 cut:
 * every failure must leave the song's bytes as they were, and no copy may stay behind.
 */
class SafeTrimTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val original = TestMp3.file(TestMp3.id3v2("TIT2 test"), TestMp3.frames(400))
    private val store = FakeSongFileStore(original)
    private var decodedMs: Long? = null
    private var decodeCalls = 0
    private var freeBytes = Long.MAX_VALUE
    private val workDir get() = File(temp.root, "work")
    private val rescueDir get() = File(temp.root, "rescue")

    private fun trim(startMs: Long = 2000, endMs: Long? = 8000): SafeTrim.Outcome {
        val procedure = SafeTrim(
            store,
            { extension -> if (extension == "mp3") Mp3Cutter() else null },
            { file ->
                decodeCalls++
                // Decodes like the real thing: the cut file's frames, unless a test sets a length.
                decodedMs ?: ((file.length() - TestMp3.id3v2("TIT2 test").size) / TestMp3.FRAME_BYTES * 1152 * 1000 / 44100)
            },
            workDir,
            rescueDir,
        ) { freeBytes }
        return procedure.trim(ID, TrimRange(startMs, endMs))
    }

    private fun assertUntouchedAndClean() {
        assertArrayEquals(original, store.bytes)
        assertTrue(workDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun cutsAndWritesTheSongInPlace() {
        val outcome = trim()
        assertNull(outcome.problem)
        assertEquals(1, store.overwriteCount)
        assertTrue(store.bytes.size < original.size)
        assertTrue(outcome.durationMs in 5950..6050)
        assertTrue(workDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun aCutCopyOfTheWrongLengthLeavesTheSong() {
        decodedMs = 9000
        assertEquals(TrimProblem.VERIFY_FAILED, trim().problem)
        assertEquals(0, store.overwriteCount)
        assertUntouchedAndClean()
    }

    @Test
    fun aCutCopyThatDoesNotDecodeLeavesTheSong() {
        val procedure = SafeTrim(store, { Mp3Cutter() }, { null }, workDir, rescueDir) { freeBytes }
        assertEquals(TrimProblem.VERIFY_FAILED, procedure.trim(ID, TrimRange(2000, 8000)).problem)
        assertUntouchedAndClean()
    }

    @Test
    fun aWriteThatFailsHalfwayPutsTheOldBytesBack() {
        store.failNextOverwriteHalfway = true
        assertEquals(TrimProblem.WRITE_FAILED, trim().problem)
        assertEquals(2, store.overwriteCount)
        assertUntouchedAndClean()
        assertFalse(rescueDir.exists())
    }

    @Test
    fun whenPuttingBackFailsTooTheOldFileIsRescued() {
        store.failNextOverwriteHalfway = true
        store.failAllOverwritesAfterFirst = true
        assertEquals(TrimProblem.RESTORE_FAILED, trim().problem)
        assertArrayEquals(original, File(rescueDir, "song.mp3").readBytes())
        assertTrue(workDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun refusalsBeforeAnyCopy() {
        store.displayName = "song.flac"
        assertEquals(TrimProblem.UNSUPPORTED_FILE_TYPE, trim().problem)
        store.displayName = "song.mp3"
        assertEquals(TrimProblem.BAD_RANGE, trim(2000, 2500).problem)
        store.isWritable = false
        assertEquals(TrimProblem.STORAGE_NOT_WRITABLE, trim().problem)
        store.isWritable = true
        freeBytes = original.size.toLong()
        assertEquals(TrimProblem.NOT_ENOUGH_SPACE, trim().problem)
        freeBytes = Long.MAX_VALUE
        store.denyWrite = true
        assertEquals(TrimProblem.ACCESS_DENIED, trim().problem)
        store.isPresent = false
        assertEquals(TrimProblem.FILE_NOT_FOUND, trim().problem)
        assertEquals(1, decodeCalls) // only the access-denied try got as far as the check
        assertUntouchedAndClean()
    }

    @Test
    fun aFileTheCutterCanNotReadIsACutFailure() {
        store.bytes = ByteArray(10_000)
        assertEquals(TrimProblem.CUT_FAILED, trim().problem)
        assertEquals(0, store.overwriteCount)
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

    private companion object {
        const val ID = 42L
    }
}
