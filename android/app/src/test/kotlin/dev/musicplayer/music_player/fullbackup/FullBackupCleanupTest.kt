package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.provider.DocumentsContract
import dev.musicplayer.music_player.songfile.FakePickedFolder
import dev.musicplayer.music_player.songfile.PickedFolderSongFileTarget
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupCleanupTest {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private lateinit var folder: FakePickedFolder
    private val notes by lazy { FullBackupNotes(app, appRun = "first") }
    private val others = setOf("full-backup-2026-12-01-0900.zip", ".suzu-somebody-else.zip", "holiday.jpg")

    @Before
    fun setUp() {
        folder = Robolectric.setupContentProvider(FakePickedFolder::class.java, FakePickedFolder.AUTHORITY)
        others.forEach { folder.addFile(it, byteArrayOf(1)) }
    }

    private fun target() = PickedFolderSongFileTarget(app.contentResolver, FakePickedFolder.TREE)
    private fun cleanup(run: String = "next") = FullBackupCleanup(FullBackupNotes(app, run)) { target() }
    private fun names() = folder.filesOnStorage().keys
    private fun noteCount() = FullBackupNotes(app, "a later run").ofEndedBackups().size

    private fun halfBackup(change: (FullBackupNote) -> FullBackupNote = { it }): FullBackupNote =
        change(notes.begin(NAME, FakePickedFolder.TREE)).also {
            notes.write(it)
            target().create(it.temporaryName)
            assertEquals(others.size + 1, names().size)
        }

    @Test
    fun `only the half file goes, and it is told once`() {
        halfBackup()
        cleanup().cleanUp()
        assertEquals(others, names())
        assertEquals(NAME, cleanup("after that").takeInterrupted())
        assertNull(cleanup("after that").takeInterrupted())
        assertEquals(0, noteCount())
    }

    @Test
    fun `a backup that this run is writing is left alone`() {
        halfBackup()
        val small = notes.newSmallZip().apply { writeBytes(byteArrayOf(1)) }
        assertNull(cleanup("first").takeInterrupted())
        assertEquals(others.size + 1, names().size)
        assertTrue(small.exists())
        cleanup().cleanUp()
        assertFalse(small.exists())
    }

    @Test
    fun `while the card is out the note stays, and the half file goes when it is back`() {
        halfBackup()
        folder.isOutOfReach = true
        assertEquals(NAME, cleanup().takeInterrupted())
        repeat(20) { assertNull(cleanup("run $it").takeInterrupted()) }
        assertEquals(1, noteCount())
        folder.isOutOfReach = false
        assertNull(cleanup().takeInterrupted())
        assertEquals(others, names())
        assertEquals(0, noteCount())
    }

    @Test
    fun `a file that can't be deleted keeps its note`() {
        halfBackup()
        folder.canDelete = false
        cleanup().cleanUp()
        assertEquals(1, noteCount())
        folder.canDelete = true
        cleanup().cleanUp()
        assertEquals(others, names())
    }

    @Test
    fun `a backup that got its name was saved, also when only a later start can see it`() {
        val note = halfBackup { it.copy(isPublishing = true) }
        folder.isOutOfReach = true
        assertNull(cleanup().takeInterrupted())
        assertEquals(1, noteCount())
        folder.isOutOfReach = false
        val children = names() - others
        target().publish(DocumentsContract.buildDocumentUriUsingTree(FakePickedFolder.TREE, children.single()), note.fileName)
        assertNull(cleanup().takeInterrupted())
        assertEquals(others + NAME, names())
        assertEquals(0, noteCount())
    }

    @Test
    fun `a backup cut off just before it got its name is told`() {
        halfBackup { it.copy(isPublishing = true) }
        cleanup().cleanUp()
        assertEquals(others, names())
        assertEquals(NAME, cleanup().takeInterrupted())
        assertNull(cleanup().takeInterrupted())
    }

    @Test
    fun `a failed backup that could not be deleted goes in the same run, untold`() {
        notes.leaveForCleanup(halfBackup())
        assertNull(cleanup("first").takeInterrupted())
        assertEquals(others, names())
        assertEquals(0, noteCount())
    }

    @Test
    fun `a damaged note is thrown away`() {
        app.getSharedPreferences("unfinished_full_backups", 0).edit().putString("x", "{").commit()
        assertNull(cleanup().takeInterrupted())
        assertEquals(others, names())
        assertTrue(app.getSharedPreferences("unfinished_full_backups", 0).all.isEmpty())
    }

    private companion object {
        const val NAME = "full-backup-2026-12-29-1005.zip"
    }
}
