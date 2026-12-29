package dev.musicplayer.music_player.bridge

import android.net.Uri
import android.os.Looper
import dev.musicplayer.music_player.fullbackup.FullBackupEnd
import dev.musicplayer.music_player.fullbackup.FullBackupJobsKit
import dev.musicplayer.music_player.fullbackup.FullBackupState
import dev.musicplayer.music_player.fullbackup.LeftOutSong
import dev.musicplayer.music_player.fullbackup.javaZip
import dev.musicplayer.music_player.fullbackup.madeUpBytes
import dev.musicplayer.music_player.songfile.FakePickedFolder
import dev.musicplayer.music_player.system.PickedFolder
import java.io.File
import kotlin.concurrent.thread
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.async
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupBridgeTest {
    private val kit = FullBackupJobsKit()
    private val process = kit.Process("first")
    private val told = ArrayList<FullBackupStateData>()
    private val smallZip = File(kit.app.cacheDir, "small.zip").apply { writeBytes(javaZip(mapOf("backup.json" to madeUpBytes(1, 100)))) }
    private val bridge = open()

    private fun open(of: FullBackupJobsKit.Process = process, into: MutableList<FullBackupStateData> = told) =
        FullBackupBridge(of.jobs, of.notes::takeSmallZip, { PickedFolder(it, "primary", "Backups", "Backups") }) { into += it }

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

    private fun request(treeUri: Uri = FakePickedFolder.TREE) = FullBackupRequestData(
        smallZipPath = smallZip.path,
        treeUri = treeUri.toString(),
        songs = FullBackupJobsKit.SONGS.map { FullBackupSongData(it.mediaStoreId, it.path, it.title, it.isMissing) },
        songBytes = 900_000,
        limits = FullBackupLimitsData(maxEntries = 100, maxListBytes = 100_000, maxNamePartBytes = 255, maxNameParts = 32),
        maxMusicListBytes = 100_000,
    )

    @Test
    fun `the small backup is taken over before the answer, and only by a backup that starts`() {
        assertTrue(ask { bridge.startBackup(request()) })
        assertFalse(smallZip.exists())
        assertEquals(1, kit.smallZips())
        smallZip.writeText("the next")
        assertFalse(ask { bridge.startBackup(request()) })
        assertEquals("the next", smallZip.readText())
        assertEquals(1, kit.smallZips())
    }

    @Test
    fun `without a small backup or a folder nothing starts`() {
        assertThrows(BridgeError::class.java) { ask { bridge.startBackup(request(Uri.parse("content://other/file"))) } }
        assertTrue(smallZip.exists())
        smallZip.delete()
        assertThrows(BridgeError::class.java) { ask { bridge.startBackup(request()) } }
        assertNull(process.jobs.state.value)
        assertEquals(0, kit.smallZips())
    }

    @Test
    fun `Flutter gets the start, few steps and one end`() {
        val parts = 5_000
        kit.save = { _, onProgress ->
            for (part in 0..parts) {
                onProgress(part * 3 / parts, 900_000L * part / parts)
                // Each state is taken before the next one, so none is skipped.
                shadowOf(Looper.getMainLooper()).idle()
            }
            FullBackupEnd.Saved("full.zip", 2, 5_000_000_000, listOf(LeftOutSong("/a.mp3", "A", "EIO")))
        }
        ask { bridge.startBackup(request()) }
        process.run()
        waitUntil { told.last().end != null }
        assertTrue("${told.size}", told.size in 100..200)
        assertEquals("nothing is copied yet", listOf<Long?>(0, 3, null), told.first().run { listOf(songsDone, songCount, percent) })
        assertEquals(listOf<Long?>(0, 3, 0), told[1].run { listOf(songsDone, songCount, percent) })
        assertEquals(1, told.count { it.end != null })
        val end = told.last()
        assertEquals(FullBackupEndData.SAVED, end.end)
        assertEquals("Backups", end.folder?.label)
        assertEquals("full.zip", end.fileName)
        assertEquals(listOf<Long?>(2, 5_000_000_000), listOf(end.songCount, end.savedBytes))
        assertEquals(listOf(Triple("/a.mp3", "A", "EIO")), end.leftOut.map { Triple(it.path, it.title, it.reason) })
    }

    @Test
    fun `no room says what is needed and what is free`() {
        kit.save = { _, _ -> FullBackupEnd.NoRoom(500, 7) }
        ask { bridge.startBackup(request()) }
        process.run()
        val end = ask { bridge.state() }!!
        assertEquals(FullBackupEndData.NO_ROOM, end.end)
        assertEquals(listOf<Long?>(500, 7), listOf(end.neededBytes, end.freeBytes))
    }

    @Test
    fun `stop answers after the end was told`() {
        kit.save = { isStopped, onProgress ->
            onProgress(0, 0)
            while (!isStopped()) Thread.sleep(1)
            FullBackupEnd.Stopped
        }
        ask { bridge.startBackup(request()) }
        val working = thread { process.run() }
        ask { bridge.stop() }
        assertEquals(FullBackupEndData.STOPPED, told.last().end)
        working.join()
    }

    @Test
    fun `the app is swiped away - the backup goes on, and the next screen gets its end until it was seen`() {
        ask { bridge.startBackup(request()) }
        var isClosed = false
        kit.onStep = {
            if (!isClosed) bridge.close()
            isClosed = true
        }
        val toldBefore = told.size
        process.run()
        idle()
        assertTrue("${process.end}", process.end is FullBackupEnd.Saved)
        assertEquals(toldBefore, told.size)

        val later = ArrayList<FullBackupStateData>()
        val next = open(into = later)
        assertEquals(FullBackupEndData.SAVED, ask { next.state() }?.end)
        idle()
        ask { next.forgetEnd() }
        assertNull(ask { next.state() })
        assertTrue("${later.size}", later.size <= 1)
    }

    @Test
    fun `a cut-off backup of an earlier run comes by itself after the app's start`() {
        ask { bridge.startBackup(request()) }
        bridge.close()
        val restarted = kit.Process("next")
        val later = ArrayList<FullBackupStateData>()
        val next = open(restarted, later)
        assertNull(ask { next.state() })
        restarted.jobs.tellOfEarlierRun()
        waitUntil { later.isNotEmpty() }
        assertEquals(FullBackupEndData.CUT_OFF, later.single().end)
        assertTrue(restarted.jobs.state.value is FullBackupState.Ended)
    }
}
