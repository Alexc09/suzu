package dev.musicplayer.music_player.songfile

import android.app.Application
import android.net.Uri
import android.provider.MediaStore
import android.system.ErrnoException
import android.system.OsConstants
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.ParameterizedRobolectricTestRunner
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import java.io.File
import java.io.IOException
import java.util.concurrent.CancellationException

/** What must hold for both folders: a whole file or none, and no other file is touched. */
@RunWith(ParameterizedRobolectricTestRunner::class)
@Config(sdk = [29, 34])
class SongFileSaveTest(private val isPickedFolder: Boolean) {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private val song = ByteArray(600_000) { (it * 7).toByte() }
    private val otherSong = byteArrayOf(1, 2, 3)
    private lateinit var folder: TestFolder
    private lateinit var unfinished: UnfinishedSongFiles
    private val treeUri: Uri? get() = if (isPickedFolder) FakePickedFolder.TREE else null
    private var freeBytes: Long? = null
    private var onSync: () -> Unit = {}

    @Before
    fun setUp() {
        folder = if (isPickedFolder) {
            Robolectric.setupContentProvider(FakePickedFolder::class.java, FakePickedFolder.AUTHORITY)
        } else {
            Robolectric.setupContentProvider(FakeMusicStore::class.java, MediaStore.AUTHORITY)
        }
        folder.addFile(OTHER_NAME, otherSong)
        unfinished = UnfinishedSongFiles(app, appRun = "first run")
    }

    private fun publisher() = SongFilePublisher(
        app.contentResolver,
        unfinished,
        SongFileTargets(app.contentResolver, app.packageName)::of,
        freeBytesOf = { freeBytes },
        syncToDisk = {
            folder.steps.step()
            onSync()
        },
    )

    private fun wholeSong(name: String = NAME): UnfinishedSongFile =
        unfinished.begin(name, treeUri).also { unfinished.privateFile(it).writeBytes(song) }

    private fun save(
        note: UnfinishedSongFile = wholeSong(),
        beforePublish: () -> Unit = {},
        onCopied: (Long) -> Unit = {},
    ) = publisher().save(note, beforePublish = {
        folder.steps.step()
        beforePublish()
    }) {
        folder.steps.step()
        onCopied(it)
    }

    private fun problemOf(save: () -> Unit) = assertThrows(SongFileFailedException::class.java) { save() }.problem

    private fun nextStart(run: String = "next run") = SongFileCleanup(
        UnfinishedSongFiles(app, appRun = run),
        SongFileTargets(app.contentResolver, app.packageName)::of,
    )

    private fun names() = folder.filesOnStorage().keys

    private fun assertOtherSongIsUntouched() =
        assertArrayEquals(otherSong, folder.filesOnStorage()[OTHER_NAME])

    private fun assertNothingIsLeft(where: String = "") {
        assertEquals(where, setOf(OTHER_NAME), names())
        assertOtherSongIsUntouched()
    }

    private fun privateFiles() = unfinished.privateFolder.list().orEmpty().toList()

    @Test
    fun aWholeFileIsThereUnderItsNameAndNothingElse() {
        var namesBeforePublish = emptySet<String>()
        var copied = 0L
        val saved = save(beforePublish = { namesBeforePublish = names() }) { copied = it }
        assertEquals(NAME, saved.fileName)
        assertEquals(song.size.toLong(), saved.bytes)
        assertEquals(song.size.toLong(), copied)
        assertEquals(!isPickedFolder, saved.mediaStoreId != null)
        assertEquals(setOf(OTHER_NAME, NAME), names())
        assertArrayEquals(song, folder.filesOnStorage()[NAME])
        assertOtherSongIsUntouched()
        // Until then it was hidden, under a name that is not the song's.
        assertEquals(2, namesBeforePublish.size)
        assertTrue((namesBeforePublish - OTHER_NAME).single().let { it.startsWith(".") && "Song" !in it })
        assertEquals(emptyList<String>(), privateFiles())
        assertNull(nextStart().takeInterrupted())
        assertEquals(setOf(OTHER_NAME, NAME), names())
    }

    @Test
    fun aTakenNameIsFoundBeforeAnythingIsWritten() {
        folder.addFile("SONG \u00E9 (edited).MP3", otherSong)
        var copied = 0L
        assertEquals(SongFileProblem.NAME_TAKEN, problemOf { save { copied = it } })
        assertEquals(0L, copied)
        assertEquals(setOf(OTHER_NAME, "SONG \u00E9 (edited).MP3"), names())
    }

    @Test
    fun aNameTakenWhileCopyingIsNotWrittenOver() {
        assertEquals(
            SongFileProblem.NAME_TAKEN,
            problemOf { save(beforePublish = { folder.addFile(NAME, otherSong) }) },
        )
        assertEquals(setOf(OTHER_NAME, NAME), names())
        assertArrayEquals(otherSong, folder.filesOnStorage()[NAME])
    }

    @Test
    fun aNameOf255BytesIsKept() {
        val name = "曲".repeat(83) + "ab.mp3"
        assertEquals(255, name.toByteArray().size)
        assertEquals(name, save(wholeSong(name)).fileName)
        assertEquals(setOf(OTHER_NAME, name), names())
    }

    @Test
    fun aFailureAtAnyStepLeavesNothing() {
        var step = 1
        while (true) {
            var wasRenamed = false
            folder.steps.stopAt(step) {
                wasRenamed = isPickedFolder && NAME in names()
                throw IllegalStateException("Step $step fails")
            }
            val saved = try {
                save()
            } catch (e: SongFileFailedException) {
                null
            }
            if (!folder.steps.wasReached) break
            folder.steps.stopAt(0) {}
            when {
                saved != null -> assertArrayEquals("Step $step", song, folder.filesOnStorage()[NAME])
                // The folder app renamed the file and then said that it failed: whole, but not known.
                wasRenamed -> assertArrayEquals("Step $step", song, folder.filesOnStorage()[NAME])
                else -> assertNothingIsLeft("Step $step")
            }
            assertNull("Step $step was told already", nextStart("run after $step").takeInterrupted())
            assertEquals("Step $step", emptyList<String>(), privateFiles())
            startAgainWithEmptyFolder()
            step++
        }
        assertTrue("Only $step steps", step > MIN_STEPS)
    }

    @Test
    fun anAppClosedAtAnyStepLeavesNothingAfterTheNextStart() {
        var step = 1
        while (true) {
            var interrupted: String? = null
            var left = emptyMap<String, ByteArray>()
            folder.steps.stopAt(step) {
                // Nothing of the closed app runs any more: this is what the next start finds.
                interrupted = nextStart("run after $step").takeInterrupted()
                left = folder.filesOnStorage()
                assertNull(nextStart("run after $step").takeInterrupted())
                assertEquals("Step $step", emptyList<String>(), privateFiles())
                throw AppClosed()
            }
            try {
                save()
            } catch (e: AppClosed) {
                // The save of the closed app.
            }
            if (!folder.steps.wasReached) break
            folder.steps.stopAt(0) {}
            assertArrayEquals(otherSong, left[OTHER_NAME])
            if (NAME in left) {
                assertEquals("Step $step", setOf(OTHER_NAME, NAME), left.keys)
                assertArrayEquals("Step $step", song, left[NAME])
                assertNull("Step $step", interrupted)
            } else {
                assertEquals("Step $step", setOf(OTHER_NAME), left.keys)
                assertEquals("Step $step", NAME, interrupted)
            }
            startAgainWithEmptyFolder()
            step++
        }
        assertTrue("Only $step steps", step > MIN_STEPS)
    }

    private fun startAgainWithEmptyFolder() {
        app.getSharedPreferences("unfinished_song_files", 0).edit().clear().commit()
        unfinished.privateFolder.deleteRecursively()
        setUp()
    }

    @Test
    fun anAppClosedBeforeTheFolderIsReachedIsToldOnce() {
        wholeSong()
        assertEquals(NAME, nextStart().takeInterrupted())
        assertNull(nextStart().takeInterrupted())
        assertEquals(emptyList<String>(), privateFiles())
        assertNothingIsLeft()
    }

    @Test
    fun aCleanUpBeforeTheNextSaveKeepsTheMessage() {
        wholeSong()
        nextStart().cleanUp()
        assertEquals(emptyList<String>(), privateFiles())
        assertEquals(NAME, nextStart().takeInterrupted())
        assertNull(nextStart().takeInterrupted())
    }

    @Test
    fun aCleanUpLeavesTheSaveThatIsRunningAlone() {
        save { nextStart(run = "first run").cleanUp() }
        assertArrayEquals(song, folder.filesOnStorage()[NAME])
    }

    @Test
    fun theCopyThatAClosedAppWasTaggingIsDeleted() {
        wholeSong()
        val copy = copyBeingTagged()
        nextStart().cleanUp()
        assertFalse(copy.exists())
        assertFalse(unfinished.tagFolder.exists())
    }

    @Test
    fun aCleanUpLeavesTheCopyThatIsBeingTaggedAlone() {
        val note = wholeSong()
        val copy = copyBeingTagged()
        nextStart(run = "first run").cleanUp()
        assertTrue(copy.exists())
        // Nobody saves any more, so the next clean-up may delete it.
        unfinished.forget(note)
        nextStart(run = "first run").cleanUp()
        assertFalse(copy.exists())
    }

    private fun copyBeingTagged(): File {
        unfinished.tagFolder.mkdirs()
        return File(unfinished.tagFolder, "work.mp3").apply { writeBytes(song) }
    }

    @Test
    fun aCancelLeavesNothingUntilTheFileIsPublished() {
        assertThrows(CancellationException::class.java) { save { throw CancellationException() } }
        assertNothingIsLeft()
        assertThrows(CancellationException::class.java) { save(beforePublish = { throw CancellationException() }) }
        assertNothingIsLeft()
        assertNull(nextStart().takeInterrupted())
    }

    @Test
    fun anotherTryUnderAnotherNameOnlyCopies() {
        folder.addFile(NAME, otherSong)
        val note = wholeSong()
        assertEquals(SongFileProblem.NAME_TAKEN, problemOf { save(note) })
        assertEquals("Song 2.mp3", save(note.copy(fileName = "Song 2.mp3")).fileName)
        assertArrayEquals(song, folder.filesOnStorage()["Song 2.mp3"])
        assertEquals(emptyList<String>(), privateFiles())
    }

    @Test
    fun tooLittleRoomIsSaidBeforeTheFirstByte() {
        freeBytes = song.size - 1L
        var copied = 0L
        assertEquals(SongFileProblem.NO_SPACE, problemOf { save { copied = it } })
        assertEquals(0L, copied)
        assertNothingIsLeft()
    }

    @Test
    fun aFullStorageAndAFileTooLargeForItAreToldApart() {
        fun problemWith(errno: Int): SongFileProblem {
            onSync = { throw ErrnoException("fsync", errno) }
            return problemOf { save() }.also { assertNothingIsLeft() }
        }
        assertEquals(SongFileProblem.NO_SPACE, problemWith(OsConstants.ENOSPC))
        assertEquals(SongFileProblem.TOO_LARGE, problemWith(OsConstants.EFBIG))
        assertEquals(SongFileProblem.WRITE_FAILED, problemWith(OsConstants.EIO))
    }

    @Test
    fun aFolderThatCanNotSyncSavesAllTheSame() {
        onSync = { throw ErrnoException("fsync", OsConstants.EINVAL) }
        save()
        assertArrayEquals(song, folder.filesOnStorage()[NAME])
    }

    @Test
    fun aCopyThatIsCutShortIsNotSaved() {
        val note = wholeSong()
        assertEquals(
            SongFileProblem.WRITE_FAILED,
            problemOf { save(note) { throw IOException("The storage is gone") } },
        )
        assertNothingIsLeft()
        assertFalse(privateFiles().isEmpty())
    }

    private class AppClosed : Error()

    companion object {
        const val NAME = "Song \u00C9 (Edited).mp3"
        const val OTHER_NAME = "Other song.mp3"
        const val MIN_STEPS = 15

        @JvmStatic
        @ParameterizedRobolectricTestRunner.Parameters(name = "picked folder: {0}")
        fun folders(): List<Array<Any>> = listOf(arrayOf(false), arrayOf(true))
    }
}
