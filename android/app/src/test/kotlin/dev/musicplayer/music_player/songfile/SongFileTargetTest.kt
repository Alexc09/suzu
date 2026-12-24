package dev.musicplayer.music_player.songfile

import android.app.Application
import android.provider.MediaStore
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

/** What is special about each of the two folders. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileTargetTest {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private val song = ByteArray(1000) { it.toByte() }
    private val otherSong = byteArrayOf(1, 2, 3)
    private val targets get() = SongFileTargets(app.contentResolver, app.packageName)

    private fun musicStore() = Robolectric.setupContentProvider(FakeMusicStore::class.java, MediaStore.AUTHORITY)

    private fun pickedFolder() =
        Robolectric.setupContentProvider(FakePickedFolder::class.java, FakePickedFolder.AUTHORITY)

    private fun save(note: UnfinishedSongFile, unfinished: UnfinishedSongFiles, onCopied: (Long) -> Unit = {}) =
        SongFilePublisher(app.contentResolver, unfinished, targets::of, freeBytesOf = { null }, syncToDisk = {})
            .save(note, onCopied = onCopied)

    private fun saveInto(isPicked: Boolean, onCopied: (Long) -> Unit = {}): SavedSongFile {
        val unfinished = UnfinishedSongFiles(app)
        val note = unfinished.begin(NAME, if (isPicked) FakePickedFolder.TREE else null)
        unfinished.privateFile(note).writeBytes(song)
        return save(note, unfinished, onCopied)
    }

    private fun problemOf(save: () -> Unit) = assertThrows(SongFileFailedException::class.java) { save() }.problem

    private fun cleanup(run: String) = SongFileCleanup(UnfinishedSongFiles(app, appRun = run), targets::of)

    @Test
    fun namesThatAreOneFileForTheStorage() {
        assertTrue(isSameFileName("Caf\u00E9.mp3", "CAFE\u0301.MP3"))
        assertFalse(isSameFileName("Cafe.mp3", "Caf\u00E9.mp3"))
    }

    @Test
    fun theSongGoesToMusicSuzu() {
        val store = musicStore()
        saveInto(isPicked = false)
        assertEquals("Music/Suzu", store.lastInsertedPath)
    }

    @Test
    fun aNameTakenByAFileThatAndroidHidesIsFoundAfterwards() {
        val store = musicStore()
        store.addFileWithoutRow(NAME, otherSong)
        assertEquals(SongFileProblem.NAME_TAKEN, problemOf { saveInto(isPicked = false) })
        assertEquals(setOf(NAME), store.filesOnStorage().keys)
        assertArrayEquals(otherSong, store.filesOnStorage()[NAME])
    }

    @Test
    fun cleaningUpMusicSuzuTakesOnlyAPendingFileOfThisApp() {
        val store = musicStore()
        val target = targets.of(null)!!
        store.addFile("suzu-1.mp3", otherSong, isPending = true, owner = "another.app")
        store.addFile("suzu-2.mp3", otherSong, isPending = false, owner = app.packageName)
        store.addFile("suzu-3.mp3", otherSong, isPending = true, owner = app.packageName)
        assertEquals(HalfFile.NOT_THERE, target.removeHalfFile("suzu-1.mp3"))
        assertEquals(HalfFile.NOT_THERE, target.removeHalfFile("suzu-2.mp3"))
        assertEquals(setOf("suzu-1.mp3", "suzu-2.mp3", "suzu-3.mp3"), store.filesOnStorage().keys)
        assertEquals(HalfFile.REMOVED, target.removeHalfFile("suzu-3.mp3"))
        assertEquals(setOf("suzu-1.mp3", "suzu-2.mp3"), store.filesOnStorage().keys)
    }

    @Test
    fun cleaningUpAPickedFolderTakesOnlyTheNotedFile() {
        val folder = pickedFolder()
        listOf(".suzu-1.mp3", ".suzu-2.mp3", "suzu-1.mp3", NAME).forEach { folder.addFile(it, otherSong) }
        assertEquals(HalfFile.REMOVED, targets.of(FakePickedFolder.TREE)!!.removeHalfFile("suzu-1.mp3"))
        assertEquals(setOf(".suzu-2.mp3", "suzu-1.mp3", NAME), folder.filesOnStorage().keys)
    }

    @Test
    @Config(sdk = [28])
    fun android9NeedsAPickedFolder() {
        assertNull(targets.of(null))
        assertEquals(SongFileProblem.FOLDER_UNAVAILABLE, problemOf { saveInto(isPicked = false) })
        pickedFolder()
        assertEquals(NAME, saveInto(isPicked = true).fileName)
    }

    @Test
    fun aPickedFolderThatWasDeleted() {
        pickedFolder().deleteFolder()
        assertEquals(SongFileProblem.FOLDER_UNAVAILABLE, problemOf { saveInto(isPicked = true) })
        assertEquals(SongFileProblem.FOLDER_UNAVAILABLE, problemOf { targets.of(FakePickedFolder.TREE)!!.names() })
    }

    @Test
    fun aPickedFolderWithoutAccess() {
        pickedFolder().isOutOfReach = true
        assertEquals(SongFileProblem.FOLDER_UNAVAILABLE, problemOf { saveInto(isPicked = true) })
    }

    @Test
    fun aFolderWhoseFilesCanNotBeRenamedIsRefusedBeforeTheCopy() {
        val folder = pickedFolder().apply { canRename = false }
        var copied = 0L
        assertEquals(SongFileProblem.FOLDER_UNAVAILABLE, problemOf { saveInto(isPicked = true) { copied = it } })
        assertEquals(0L, copied)
        assertEquals(emptySet<String>(), folder.filesOnStorage().keys)
    }

    @Test
    fun aFolderAppThatReplacesFilesGetsNoChanceTo() {
        val folder = pickedFolder().apply { replacesOnRename = true }
        assertEquals(
            SongFileProblem.NAME_TAKEN,
            problemOf { saveInto(isPicked = true) { folder.addFile(NAME, otherSong) } },
        )
        assertEquals(setOf(NAME), folder.filesOnStorage().keys)
        assertArrayEquals(otherSong, folder.filesOnStorage()[NAME])
    }

    @Test
    fun aCardTakenOutWhileCopyingIsClearedOnceItIsBack() {
        val folder = pickedFolder()
        val problem = problemOf {
            saveInto(isPicked = true) {
                folder.isOutOfReach = true
                throw IllegalStateException("The card is out")
            }
        }
        assertEquals(SongFileProblem.FOLDER_UNAVAILABLE, problem)
        assertNull(cleanup("second run").takeInterrupted())
        assertEquals(1, folder.filesOnStorage().size)
        folder.isOutOfReach = false
        assertNull(cleanup("third run").takeInterrupted())
        assertEquals(emptySet<String>(), folder.filesOnStorage().keys)
    }

    @Test
    fun anInterruptedSaveOnACardThatIsOutIsToldOnceAndClearedLater() {
        val folder = pickedFolder()
        val unfinished = UnfinishedSongFiles(app, appRun = "first run")
        val note = unfinished.begin(NAME, FakePickedFolder.TREE)
        folder.addFile("." + note.temporaryName, otherSong)
        folder.isOutOfReach = true
        assertEquals(NAME, cleanup("second run").takeInterrupted())
        assertNull(cleanup("third run").takeInterrupted())
        folder.isOutOfReach = false
        assertNull(cleanup("fourth run").takeInterrupted())
        assertEquals(emptySet<String>(), folder.filesOnStorage().keys)
        assertTrue(UnfinishedSongFiles(app, appRun = "fifth run").fromEarlierRuns().isEmpty())
    }

    @Test
    fun aHalfFileThatCanNotBeDeletedIsClearedAtTheNextStart() {
        val folder = pickedFolder().apply { canDelete = false }
        problemOf { saveInto(isPicked = true) { throw IllegalStateException("The copy fails") } }
        assertEquals(1, folder.filesOnStorage().size)
        folder.canDelete = true
        assertNull(cleanup("next run").takeInterrupted())
        assertEquals(emptySet<String>(), folder.filesOnStorage().keys)
    }

    @Test
    fun notesOfFoldersThatNeverComeBackDoNotPileUp() {
        pickedFolder().isOutOfReach = true
        var now = 0L
        val unfinished = UnfinishedSongFiles(app, appRun = "first run", nowMs = { now++ })
        repeat(15) { unfinished.leaveForNextStart(unfinished.begin("$it.mp3", FakePickedFolder.TREE)) }
        cleanup("second run").takeInterrupted()
        cleanup("third run").takeInterrupted()
        assertEquals(10, UnfinishedSongFiles(app, appRun = "fourth run").fromEarlierRuns().size)
    }

    private companion object {
        const val NAME = "Song (Edited).mp3"
    }
}
