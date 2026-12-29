package dev.musicplayer.music_player.bridge

import android.net.Uri
import android.os.Looper
import android.system.ErrnoException
import android.system.OsConstants
import dev.musicplayer.music_player.fullbackup.FullBackupJobsKit
import dev.musicplayer.music_player.fullbackup.FullBackupTurn
import dev.musicplayer.music_player.fullbackup.ListedSong
import dev.musicplayer.music_player.fullbackup.RestoredSong
import dev.musicplayer.music_player.fullbackup.SMALL_FILES
import dev.musicplayer.music_player.fullbackup.SongOutcome
import dev.musicplayer.music_player.fullbackup.SongProblem
import dev.musicplayer.music_player.fullbackup.SongRestoreEnd
import dev.musicplayer.music_player.fullbackup.SongRestoreJobsKit
import dev.musicplayer.music_player.fullbackup.SongRestoreProgress
import dev.musicplayer.music_player.fullbackup.javaZip
import dev.musicplayer.music_player.system.PickedFileUnreadableException
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.async
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongRestoreBridgeTest {
    private val kit = SongRestoreJobsKit()
    private val turn = FullBackupTurn()
    private val process = kit.Process("first", turn)
    private val told = ArrayList<SongRestoreStateData>()
    private var openingError: IOException? = null
    private val bridge = open()

    @Before
    fun setUp() = kit.reset()

    private fun open(of: SongRestoreJobsKit.Process = process, into: MutableList<SongRestoreStateData> = told) = SongRestoreBridge(
        of.jobs,
        of.waiting,
        { uri, limits -> openingError?.let { throw it } ?: of.opener(limits).open(uri) },
        { tree, name -> Uri.withAppendedPath(tree, name).takeIf { name == "full.zip" } },
    ) { into += it }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun waitUntil(isTrue: () -> Boolean) {
        val giveUpAt = System.nanoTime() + 10_000_000_000
        while (!isTrue()) {
            check(System.nanoTime() < giveUpAt) { "It did not come" }
            idle()
            Thread.sleep(1)
        }
    }

    /** The answer of a call from Flutter, with the main thread at work meanwhile. */
    private fun <T> ask(call: suspend () -> T): T {
        val answer = MainScope().async { runCatching { call() } }
        waitUntil { answer.isCompleted }
        return answer.getCompleted().getOrThrow()
    }

    private fun limits(musicListBytes: Long = 100_000) = SongRestoreLimitsData(
        FullBackupLimitsData(maxEntries = 100, maxListBytes = 100_000, maxNamePartBytes = 255, maxNameParts = 32),
        musicListBytes, 5_000, 5_000, 5_000, 5_000,
    )

    private fun request(smallZipPath: String) = SongRestoreRequestData("content://picked/1", smallZipPath, 2, limits())

    @Test
    fun `a whole restore, in the order of the page's calls`() {
        assertTrue(bridge.canRestoreSongs())
        assertEquals("content://tree/full.zip", ask { bridge.addressInFolder("content://tree", "full.zip") })
        assertNull(ask { bridge.addressInFolder("content://tree", "other.zip") })
        val opened = ask { bridge.openBackup("content://picked/1", limits()) }
        assertEquals(OpenedBackupKind.FULL, opened.kind)
        assertEquals(listOf<Long>(2, 1, 1, 0, 0, 1), opened.counts!!.run { listOf(toAdd, hereAlready, inTheWay, twins, notRestorable, toOtherFolder) })
        assertTrue(ask { bridge.startRestore(request(opened.smallZipPath!!)) })
        assertFalse(File(opened.smallZipPath!!).exists())
        assertNull(ask { bridge.unfinishedRestore() })
        process.jobs.runWaiting { false }
        waitUntil { told.last().end != null }
        assertEquals(listOf(SongRestoreEndData.SONGS_BACK, 2L), told.last().run { listOf(end, addedSongs) })
        ask { bridge.forgetRestoreEnd() }
        assertNull(ask { bridge.restoreState() })

        val unfinished = ask { bridge.unfinishedRestore() }!!
        assertTrue(File(unfinished.smallZipPath).exists())
        val songs = ask { bridge.placedSongs(unfinished.id, 0) }
        assertEquals(kit.songs.map { it.first }, songs.map { it.path })
        assertEquals(listOf(true, true, false, false), songs.map { it.isNew })
        assertEquals("${SongRestoreJobsKit.PHONE}/Music/Songs/two.mp3", songs[1].pathHere)
        assertEquals(listOf(SongLeftOutReason.IN_THE_WAY, kit.songs[3].first, null), songs[3].run { listOf(reason, fileInTheWay, pathHere) })
        ask { bridge.forgetUnfinishedRestore(unfinished.id) }
        assertNull(ask { bridge.unfinishedRestore() })
        assertThrows(BridgeError::class.java) { ask { bridge.placedSongs(unfinished.id, 0) } }
    }

    @Test
    fun `every kind of picked file, and the limit for the list of songs`() {
        fun kindOf(zip: ByteArray, limits: SongRestoreLimitsData = limits()): OpenedBackupKind {
            kit.zip = zip
            return ask { bridge.openBackup("content://picked/1", limits) }.also { if (it.kind != OpenedBackupKind.FULL) assertNull(it.smallZipPath) }.kind
        }
        val full = kit.zip
        assertEquals(OpenedBackupKind.FULL, kindOf(full))
        assertEquals(OpenedBackupKind.DAMAGED, kindOf(full, limits(musicListBytes = 100)))
        assertEquals(OpenedBackupKind.SMALL, kindOf(javaZip(SMALL_FILES)))
        assertEquals(OpenedBackupKind.NO_BACKUP, kindOf(javaZip(mapOf("a.txt" to ByteArray(3)))))
        assertEquals(OpenedBackupKind.NO_BACKUP, kindOf(ByteArray(500)))
        assertThrows(BridgeError::class.java) { kindOf(ByteArray(0)) }
    }

    @Test
    fun `a full phone has its own error code`() {
        val written = IOException("write failed: ENOSPC", ErrnoException("write", OsConstants.ENOSPC))
        for ((error, code) in listOf(
            written to PHONE_FULL_CODE,
            IOException("No space left on device") to PHONE_FULL_CODE,
            IOException("read failed", ErrnoException("read", OsConstants.EIO)) to "song-restore",
        )) {
            openingError = error
            assertEquals(code, assertThrows(BridgeError::class.java) { ask { bridge.openBackup("content://picked/1", limits()) } }.code)
        }
        // As the copies of a picked file wrap it.
        assertEquals(PHONE_FULL_CODE, phoneFullCodeOr("other", PickedFileUnreadableException("Could not read", written)))
    }

    @Test
    fun `while a backup runs no restore starts, and its small backup stays`() {
        val backup = FullBackupJobsKit().Process("both", turn)
        backup.jobs.start(backup.order())
        val smallZip = File(kit.app.cacheDir, "small.zip").apply { writeText("small") }
        assertFalse(ask { bridge.startRestore(request(smallZip.path)) })
        assertTrue(smallZip.exists())
        backup.jobs.stop()
        assertTrue(ask { bridge.startRestore(request(smallZip.path)) })
        ask { bridge.stopRestore() }
        assertEquals(SongRestoreEndData.STOPPED, told.last().end)
        assertThrows(BridgeError::class.java) { ask { bridge.startRestore(request(smallZip.path)) } }
        assertFalse(process.jobs.isBusy)
    }

    @Test
    fun `thousands of songs come in few steps and in small pieces`() {
        val count = 12_345
        val folder = "/storage/emulated/0/Music/" + "Long folder name ".repeat(8)
        val songs = List(count) {
            val song = ListedSong("music/$it.mp3", "$folder/$it.mp3", "Music/", "$it.mp3", 1, 1)
            RestoredSong(song, if (it % 3 == 0) SongOutcome.Missing(SongProblem.IN_THE_WAY, song.path) else SongOutcome.Here(song.path, isNew = true))
        }
        process.restore = { _, onProgress ->
            for (done in 0..count) {
                onProgress(SongRestoreProgress(done, count, done.toLong(), count.toLong()))
                idle()
            }
            SongRestoreEnd(songs, stop = null)
        }
        val smallZip = File(kit.app.cacheDir, "small.zip").apply { writeText("small") }
        ask { bridge.startRestore(request(smallZip.path)) }
        process.jobs.runWaiting { false }
        waitUntil { told.last().end != null }
        assertTrue("${told.size}", told.size in 100..200)
        val unfinished = ask { bridge.unfinishedRestore() }!!
        assertEquals(count.toLong(), unfinished.run { added + hereAlready + leftOut })
        val pieces = (0 until unfinished.pieceCount).map { ask { bridge.placedSongs(unfinished.id, it) } }
        assertEquals(songs.map { it.song.path }, pieces.flatten().map { it.path })
        for (piece in pieces) assertTrue(SongRestoreHostApi.codec.encodeMessage(listOf(piece))!!.position() < 500_000)
    }

    @Test
    fun `the app is swiped away - the restore goes on, and the next screen gets its end`() {
        val smallZip = File(kit.app.cacheDir, "small.zip").apply { writeText("small") }
        ask { bridge.startRestore(request(smallZip.path)) }
        bridge.close()
        process.jobs.runWaiting { false }
        assertEquals(SongRestoreEndData.SONGS_BACK, ask { open(into = ArrayList()).restoreState() }?.end)
    }

    @Test
    fun `stop answers after the end was told`() {
        process.restore = { isStopped, _ ->
            while (!isStopped()) Thread.sleep(1)
            throw IOException("made up")
        }
        val smallZip = File(kit.app.cacheDir, "small.zip").apply { writeText("small") }
        ask { bridge.startRestore(request(smallZip.path)) }
        val working = thread { process.jobs.runWaiting { false } }
        ask { bridge.stopRestore() }
        assertEquals(SongRestoreEndData.FAILED, told.last().end)
        working.join()
    }

    @Test
    @Config(sdk = [28])
    fun `before Android 10 no restore of songs starts`() {
        assertFalse(bridge.canRestoreSongs())
        val smallZip = File(kit.app.cacheDir, "small.zip").apply { writeText("small") }
        assertThrows(BridgeError::class.java) { ask { bridge.startRestore(request(smallZip.path)) } }
        assertTrue(smallZip.exists())
    }
}
