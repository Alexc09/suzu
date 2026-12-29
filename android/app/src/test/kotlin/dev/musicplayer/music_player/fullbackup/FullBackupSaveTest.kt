package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.net.Uri
import android.provider.DocumentsContract
import android.system.ErrnoException
import android.system.OsConstants
import dev.musicplayer.music_player.songfile.FakePickedFolder
import dev.musicplayer.music_player.songfile.PickedFolderSongFileTarget
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.songfile.SongStamp
import java.io.ByteArrayInputStream
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.Calendar
import java.util.TimeZone
import org.junit.Assert.assertArrayEquals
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

/** What must hold however a save ends: a whole backup or none in the folder, and no other file is touched. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupSaveTest {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private lateinit var folder: FakePickedFolder
    private val older = madeUpBytes(5, 1_000)
    private val smallFile = madeUpBytes(1, 3_000)
    private val songs = listOf("a", "b", "c").mapIndexed { index, title -> BackupSong(index + 1L, "/storage/emulated/0/Music/$title.mp3", title) }
    private val contents = songs.associate { it.mediaStoreId to madeUpBytes(it.mediaStoreId.toInt(), 300_000) }
    private var onSync: () -> Unit = {}
    private var unreadable = emptySet<String>()
    private var deleted = emptySet<String>()
    private var lyrics = emptyMap<String, ByteArray>()
    private var limits = DIRECTORY_LIMITS
    private var asked = songs
    private var songCount: Int? = null
    private var phoneFree: Long? = null
    private var maxMusicListBytes = MAX_LIST_BYTES
    private var cardFree: Long? = null
    private var nowMs = Calendar.getInstance(TimeZone.getDefault()).apply { clear(); set(2026, Calendar.DECEMBER, 29, 9, 5) }.timeInMillis

    @Before
    fun setUp() {
        folder = Robolectric.setupContentProvider(FakePickedFolder::class.java, FakePickedFolder.AUTHORITY)
        folder.addFile(OLDER, older)
        folder.addFile(STRANGER, older)
        onSync = {}
    }

    private inner class MadeUpSong(bytes: ByteArray) : OpenBackupSong {
        override val input: InputStream = ByteArrayInputStream(bytes)
        private val size = bytes.size.toLong()
        override fun stamp() = SongStamp(size, 1).also { folder.steps.step() }
        override fun close() = Unit
    }

    private fun notes(run: String = "first") = FullBackupNotes(app, run)

    private fun save(
        treeUri: Uri = FakePickedFolder.TREE,
        isStopped: () -> Boolean = { false },
        onProgress: (Int, Long) -> Unit = { _, _ -> },
    ): FullBackupEnd {
        val small = notes().newSmallZip().apply { writeBytes(javaZip(mapOf("backup.json" to smallFile))) }
        return try {
            FullBackupSave(
                app.contentResolver,
                notes(),
                limits,
                SongFileRoom(
                    File("/data/app/no_backup/full-backup"),
                    freeBytesIn = { if (it.path == "/storage/1234-ABCD") cardFree else phoneFree },
                    mounts = { "/dev/block/vold /mnt/media_rw/1234-ABCD vfat rw 0 0" },
                ),
                openSong = { song, _ ->
                    folder.steps.step()
                    if (song.title in deleted) throw FileNotFoundException("No such song")
                    if (song.title in unreadable) throw IOException("The card is out")
                    MadeUpSong(contents.getValue(song.mediaStoreId))
                },
                isDeleted = { it.title in deleted },
                lyricsOf = { lyrics[it.title] },
                targetOf = { PickedFolderSongFileTarget(app.contentResolver, FakePickedFolder.TREE) },
                syncToDisk = {
                    folder.steps.step()
                    onSync()
                },
                nowMs = { nowMs },
            ).save(FullBackupRequest(treeUri, small, asked, songBytes = asked.count { !it.isMissing } * 300_000L, maxMusicListBytes), isStopped) { step ->
                folder.steps.step()
                songCount = step.songCount
                onProgress(step.songsDone, step.copiedBytes)
            }
        } finally {
            assertFalse("The small backup is left", small.exists())
        }
    }

    private fun nextStart(run: String = "next") =
        FullBackupCleanup(notes(run)) { PickedFolderSongFileTarget(app.contentResolver, it) }

    private fun noteCount() = notes("a later run").ofEndedBackups().size

    private fun names() = folder.filesOnStorage().keys

    private fun assertOthersAreUntouched(where: String, files: Map<String, ByteArray> = folder.filesOnStorage()) {
        assertArrayEquals(where, older, files[OLDER])
        assertArrayEquals(where, older, files[STRANGER])
    }

    private fun assertNothingIsLeft(where: String = "") {
        assertEquals(where, setOf(OLDER, STRANGER), names())
        assertOthersAreUntouched(where)
    }

    private fun assertWhole(zip: ByteArray, titles: Set<String> = setOf("a", "b", "c")) {
        val entries = directoryOf(zip)
        assertArrayEquals(smallFile, readEntry(zip, entries.find("backup.json")!!))
        val list = MusicList.read(ByteArrayInputStream(readEntry(zip, entries.find(MusicList.FILE_NAME)!!)), MusicListLimits(100_000, 10, NAME_RULES))
        assertEquals(titles, list.songs.map { it.fileName.removeSuffix(".mp3") }.toSet())
        for (song in list.songs) {
            val id = songs.first { it.path == song.path }.mediaStoreId
            assertArrayEquals(contents.getValue(id), readEntry(zip, entries.find(song.entry)!!))
        }
        assertEquals(songs.size, list.songs.size + list.leftOut.size)
    }

    /** Calls [atStep] with 1, 2, 3... each time with a fresh folder and no notes, until a save has no such step. */
    private fun atEveryStep(atStep: (Int) -> Unit) {
        var step = 1
        while (true) {
            app.getSharedPreferences("unfinished_full_backups", 0).edit().clear().commit()
            setUp()
            atStep(step)
            if (!folder.steps.wasReached) break
            step++
        }
        assertTrue("Only $step steps", step > MIN_STEPS)
    }

    @Test
    fun `a list of songs that no restore reads leaves no backup`() {
        maxMusicListBytes = 100
        assertTrue(save() is FullBackupEnd.Failed)
        assertNothingIsLeft()
    }

    @Test
    fun `lyrics go into the backup, and only as many as the zip may hold`() {
        lyrics = songs.associate { it.title to "[00:01.00]${it.title}".toByteArray() }
        // The small backup's one file, three songs and their list, up to room for each lyrics file.
        for ((maxEntries, expected) in listOf(5 to 0, 8 to 0, 9 to 1, 11 to 3)) {
            limits = DIRECTORY_LIMITS.copy(maxEntries = maxEntries)
            val end = save()
            assertEquals("$maxEntries: $end", 3, (end as? FullBackupEnd.Saved)?.songCount)
            val zip = folder.filesOnStorage().getValue(NAME)
            assertWhole(zip)
            val inZip = directoryOf(zip).entries.map { it.name }.filter { it.endsWith(".lrc") }
            assertEquals(listOf("a", "b", "c").take(expected).map { "music/Music/$it.lrc" }, inZip)
            folder.deleteFile(NAME)
        }
    }

    @Test
    fun `a whole backup is there under its name and nothing else`() {
        var hidden = emptySet<String>()
        val end = save(onProgress = { _, _ -> hidden = names() - OLDER - STRANGER }) as FullBackupEnd.Saved
        val zip = folder.filesOnStorage().getValue(NAME)
        assertEquals(FullBackupEnd.Saved(NAME, 3, zip.size.toLong(), emptyList()), end)
        assertWhole(zip)
        assertEquals(setOf(OLDER, STRANGER, NAME), names())
        assertTrue("$hidden", hidden.single().startsWith(".suzu-"))
        assertEquals(0, noteCount())
        assertNull(nextStart().takeInterrupted())
        assertEquals(setOf(OLDER, STRANGER, NAME), names())
    }

    @Test
    fun `each backup gets a new name, also where a folder app would replace the file`() {
        folder.replacesOnRename = true
        val names = List(3) { (save() as FullBackupEnd.Saved).fileName }
        assertEquals(listOf(NAME, "full-backup-2026-12-29-0905-2.zip", "full-backup-2026-12-29-0905-3.zip"), names)
        folder.addFile("FULL-backup-2026-12-29-0906.ZIP", older)
        nowMs += 60_000
        assertEquals("full-backup-2026-12-29-0906-2.zip", (save() as FullBackupEnd.Saved).fileName)
        for (name in names) assertWhole(folder.filesOnStorage().getValue(name))
        assertOthersAreUntouched("")
    }

    @Test
    fun `a failure at any step leaves nothing, or a whole backup`() {
        var savedInSpite = 0
        atEveryStep { step ->
            folder.steps.stopAt(step) { throw IllegalStateException("Step $step fails") }
            val end = save()
            if (end is FullBackupEnd.Saved) {
                assertWhole(folder.filesOnStorage().getValue(end.fileName), songs.map { it.title }.toSet() - end.leftOut.map { it.title }.toSet())
                assertEquals("Step $step", setOf(OLDER, STRANGER, end.fileName), names())
                if (folder.steps.wasReached) savedInSpite++
            } else {
                assertNull("Step $step was told already", nextStart().takeInterrupted())
                assertNothingIsLeft("Step $step, $end")
            }
            assertOthersAreUntouched("Step $step")
            assertEquals("Step $step", 0, noteCount())
        }
        // A song that fails is left out, and a folder app that fails after it renamed the file.
        assertTrue("$savedInSpite", savedInSpite > 3)
    }

    @Test
    fun `an app closed at any step leaves nothing, or a whole backup, after the next start`() {
        var told = 0
        atEveryStep { step ->
            var interrupted: String? = null
            var left = emptyMap<String, ByteArray>()
            folder.steps.stopAt(step) {
                // Nothing of the closed app runs any more: this is what the next start finds.
                interrupted = nextStart("after $step").takeInterrupted()
                left = folder.filesOnStorage()
                assertNull("Step $step", nextStart("after $step").takeInterrupted())
                assertEquals("Step $step", 0, noteCount())
                throw AppClosed()
            }
            try {
                save()
            } catch (e: AppClosed) {
                // The save of the closed app.
            }
            if (!folder.steps.wasReached) return@atEveryStep
            assertOthersAreUntouched("Step $step", left)
            val backups = left.keys - OLDER - STRANGER
            if (backups.isEmpty()) {
                if (interrupted != null) told++
            } else {
                assertEquals("Step $step", setOf(NAME), backups)
                assertWhole(left.getValue(NAME))
                assertNull("Step $step", interrupted)
            }
        }
        assertTrue("$told", told > MIN_STEPS / 2)
    }

    @Test
    fun `a card taken out at any step keeps the note, and leaves nothing half when it is back`() {
        var kept = 0
        atEveryStep { step ->
            folder.steps.stopAt(step) { folder.isOutOfReach = true }
            val end = save()
            val half = names().filter { it.startsWith(".suzu-") && it != STRANGER }
            if (half.isNotEmpty()) {
                kept++
                assertFalse("Step $step", end is FullBackupEnd.Saved)
                nextStart().cleanUp()
                assertEquals("Step $step", 1, noteCount())
            }
            folder.isOutOfReach = false
            // Also without a new start of the app: before the next backup.
            assertNull("Step $step", nextStart("first").takeInterrupted())
            assertEquals("Step $step", 0, noteCount())
            val backups = names() - OLDER - STRANGER
            if (backups.isNotEmpty()) {
                assertEquals("Step $step", setOf(NAME), backups)
                assertWhole(folder.filesOnStorage().getValue(NAME))
            }
            if (end is FullBackupEnd.Saved) assertEquals("Step $step", setOf(NAME), backups)
            assertOthersAreUntouched("Step $step")
        }
        assertTrue("$kept", kept > 5)
    }

    @Test
    fun `a stop at any moment leaves nothing`() {
        var wasStopped = true
        var question = 1
        while (wasStopped) {
            var asked = 0
            val end = save(isStopped = { ++asked >= question })
            wasStopped = asked >= question
            if (wasStopped) {
                assertEquals("Question $question", FullBackupEnd.Stopped, end)
                assertNothingIsLeft("Question $question")
                assertEquals(0, noteCount())
                question++
            } else {
                assertTrue(end is FullBackupEnd.Saved)
            }
        }
        assertTrue("$question", question > songs.size * 2)
    }

    @Test
    fun `a storage that gets full or takes no larger file is told apart`() {
        phoneFree = 600L * 1024 * 1024
        onSync = { throw ErrnoException("fsync", OsConstants.ENOSPC) }
        val end = save(treeUri = PHONE) as FullBackupEnd.NoRoom
        assertEquals(phoneFree, end.freeBytes)
        onSync = { throw ErrnoException("fsync", OsConstants.EFBIG) }
        assertTrue(save() is FullBackupEnd.CardLimit)
        onSync = { throw ErrnoException("fsync", OsConstants.EIO) }
        assertTrue(save() is FullBackupEnd.Failed)
        assertNothingIsLeft()
        onSync = { throw ErrnoException("fsync", OsConstants.EINVAL) }
        assertTrue("A cloud folder can't sync", save() is FullBackupEnd.Saved)
    }

    @Test
    fun `without room not one byte is written`() {
        phoneFree = 10L * 1024 * 1024
        cardFree = 10L * 1024 * 1024
        for ((place, spare) in listOf(PHONE to 500L, CARD to 16L)) {
            val end = save(treeUri = place) { _, _ -> throw AssertionError("It began to write") } as FullBackupEnd.NoRoom
            assertEquals(10L * 1024 * 1024, end.freeBytes)
            assertTrue("${end.neededBytes}", end.neededBytes in spare * 1024 * 1024 + 900_000..(spare + 2) * 1024 * 1024)
        }
        assertNothingIsLeft()
    }

    @Test
    fun `a zip that is not whole on the disk does not get its name`() {
        onSync = {
            val half = names().single { it.startsWith(".suzu-") && it != STRANGER }
            folder.addFile(half, folder.filesOnStorage().getValue(half).copyOf(500_000))
        }
        assertTrue(save() is FullBackupEnd.Failed)
        assertNothingIsLeft()
    }

    @Test
    fun `a folder that is gone, closed to the app or can't rename is told`() {
        folder.canRename = false
        assertEquals(FullBackupEnd.FolderGone, save())
        assertNothingIsLeft()
        folder.canRename = true
        folder.isOutOfReach = true
        assertEquals(FullBackupEnd.FolderGone, save())
        folder.isOutOfReach = false
        folder.deleteFolder()
        assertEquals(FullBackupEnd.FolderGone, save())
        assertEquals(0, noteCount())
    }

    @Test
    fun `a song that can't be read is named, and with none there is no backup`() {
        unreadable = setOf("b")
        val leftOut = LeftOutSong(songs[1].path, "b", MusicList.UNREADABLE)
        val end = save() as FullBackupEnd.Saved
        assertEquals(2 to listOf(leftOut), end.songCount to end.leftOut)
        assertWhole(folder.filesOnStorage().getValue(NAME), setOf("a", "c"))
        folder.deleteFile(NAME)
        unreadable = setOf("a", "b", "c")
        assertEquals(listOf("a", "b", "c"), (save() as FullBackupEnd.NoSongReadable).leftOut.map { it.title })
        assertNothingIsLeft()
    }

    @Test
    fun `a song the library misses is taken when it is back, named when it is out of reach, and not told when it was deleted`() {
        asked = songs.map { it.copy(isMissing = it.title != "a") }
        assertEquals(3, (save() as FullBackupEnd.Saved).songCount)
        assertEquals(3, songCount)
        assertWhole(folder.filesOnStorage().getValue(NAME))
        folder.deleteFile(NAME)

        unreadable = setOf("b")
        deleted = setOf("c")
        val end = save() as FullBackupEnd.Saved
        assertEquals(1 to listOf("b"), end.songCount to end.leftOut.map { it.title })
        assertEquals("the deleted one is not counted", 2, songCount)
        folder.deleteFile(NAME)

        // The library did not know that this one is gone.
        asked = songs
        assertEquals(listOf("b", "c"), (save() as FullBackupEnd.Saved).leftOut.map { it.title })
        folder.deleteFile(NAME)
        asked = songs.map { it.copy(isMissing = true) }
        deleted = emptySet()
        unreadable = setOf("a", "b", "c")
        assertEquals(listOf("a", "b", "c"), (save() as FullBackupEnd.NoSongReadable).leftOut.map { it.title })
        assertNothingIsLeft()
    }

    @Test
    fun `songs that are back count for the room`() {
        asked = songs.map { it.copy(isMissing = it.title != "a") }
        cardFree = 0
        assertTrue((save(treeUri = CARD) as FullBackupEnd.NoRoom).neededBytes > SongFileRoom.SPARE_BYTES + 900_000)
        assertNothingIsLeft()
    }

    @Test
    fun `the expected size is a little above the real one`() {
        val small = File.createTempFile("small", ".zip").apply { writeBytes(javaZip(mapOf("backup.json" to smallFile))) }
        try {
            for ((count, songBytes) in listOf(1 to 100_000_000, 200 to 100_000, 2_000 to 10)) {
                val songs = List(count) { BackupSong(it.toLong(), "/storage/emulated/0/Music/${"曲".repeat(40)}/$it.mp3", "$it") }
                val content = madeUpBytes(3, songBytes)
                val output = Counted()
                FullBackupWriter(NAME_RULES, { PlainSong(content) }).write(output, small, songs) { _, _ -> }
                val expected = FullBackupSave.expectedBytesOf(FullBackupRequest(PHONE, small, songs, count.toLong() * songBytes, MAX_LIST_BYTES))
                assertTrue("$count songs: ${output.bytes} of $expected", output.bytes in expected - count * 6_000L - songBytes.toLong() * count / 500..expected)
            }
        } finally {
            small.delete()
        }
    }

    private class PlainSong(private val content: ByteArray) : OpenBackupSong {
        override val input: InputStream = ByteArrayInputStream(content)
        override fun stamp() = SongStamp(content.size.toLong(), 1)
        override fun close() = Unit
    }

    private class Counted : OutputStream() {
        var bytes = 0L
        override fun write(b: Int) { bytes++ }
        override fun write(from: ByteArray, at: Int, count: Int) { bytes += count }
    }

    /** Not an Exception: nothing in the app may catch the end of the app. */
    private class AppClosed : Error()

    private fun FakePickedFolder.deleteFile(name: String) =
        assertTrue(DocumentsContract.deleteDocument(app.contentResolver, DocumentsContract.buildDocumentUriUsingTree(FakePickedFolder.TREE, name)))

    private companion object {
        const val NAME = "full-backup-2026-12-29-0905.zip"
        const val OLDER = "full-backup-2026-12-01-0900.zip"
        const val STRANGER = ".suzu-somebody-else.zip"
        const val MIN_STEPS = 30
        val PHONE: Uri = DocumentsContract.buildTreeDocumentUri("com.android.externalstorage.documents", "primary:Backups")
        val CARD: Uri = DocumentsContract.buildTreeDocumentUri("com.android.externalstorage.documents", "1234-ABCD:Backups")
    }
}
