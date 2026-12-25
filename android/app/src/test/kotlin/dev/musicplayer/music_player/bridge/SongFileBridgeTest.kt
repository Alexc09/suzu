package dev.musicplayer.music_player.bridge

import android.net.Uri
import android.os.Looper
import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.HalfFile
import dev.musicplayer.music_player.songfile.MakerKit
import dev.musicplayer.music_player.songfile.SongFileFailedException
import dev.musicplayer.music_player.songfile.SongFileJobsKit
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.MADE
import dev.musicplayer.music_player.songfile.SongFileKind
import dev.musicplayer.music_player.songfile.SongFileOutcome
import dev.musicplayer.music_player.songfile.SongFilePlan
import dev.musicplayer.music_player.songfile.SongFileProblem
import dev.musicplayer.music_player.songfile.SongFileSound
import dev.musicplayer.music_player.songfile.SongFileTarget
import dev.musicplayer.music_player.system.PickedFolder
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
class SongFileBridgeTest {
    private val kit = SongFileJobsKit()
    private val phone = FakePhone()
    private val told = ArrayList<SongFileStatusData>()
    private val bridge = open()

    private fun open(into: MutableList<SongFileStatusData> = told) = SongFileBridge(kit.jobs, phone) { into += it }

    private class FakeTarget(private val names: List<String>, private val isThere: Boolean = true) : SongFileTarget {
        override fun names() = if (isThere) names else throw SongFileFailedException(SongFileProblem.FOLDER_UNAVAILABLE, "gone")
        override fun create(temporaryName: String): Uri = throw UnsupportedOperationException()
        override fun publish(file: Uri, fileName: String): Uri = throw UnsupportedOperationException()
        override fun nameOf(file: Uri): String? = null
        override fun delete(file: Uri) = false
        override fun removeHalfFile(temporaryName: String) = HalfFile.NOT_THERE
        override fun isAvailable() = isThere
    }

    private class FakePhone : SongFilePhone {
        var plan = SongFilePlan(SongFileKind.MP3, kbps = 320, lengthMs = 1_000, bytes = 40_000, neededBytes = 90_000, freeBytes = 500_000)
        var facts = SongFileFacts("Song.mp3", 7_000)
        var musicSuzu: SongFileTarget? = FakeTarget(listOf("Old.mp3"))
        var picked: SongFileTarget? = FakeTarget(listOf("Live.mp3"))

        /** Whether each sound that was taken had the equalizer. */
        val sounds = ArrayList<Boolean>()
        var now = MakerKit.PLAIN

        override fun soundNow(mediaStoreId: Long, withEqualizer: Boolean): SongFileSound {
            sounds += withEqualizer
            return now
        }

        override fun plan(song: Uri, treeUri: Uri?, sound: SongFileSound) = plan
        override fun factsOf(song: Uri) = facts
        override fun targetOf(treeUri: Uri?) = if (treeUri == null) musicSuzu else picked
        override fun describe(treeUri: Uri) = PickedFolder(treeUri, "primary", "Music/Live", "Live")
        override fun takeInterrupted(): String? = null
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    /** The answer of a call from Flutter, with the main thread at work meanwhile. */
    private fun <T> ask(call: suspend () -> T): T {
        val answer = MainScope().async { runCatching { call() } }
        val giveUpAt = System.nanoTime() + GIVE_UP_NS
        while (!answer.isCompleted) {
            check(System.nanoTime() < giveUpAt) { "No answer" }
            idle()
            Thread.sleep(1)
        }
        return answer.getCompleted().getOrThrow()
    }

    private fun request(name: String = "Mine", treeUri: String? = null, withEqualizer: Boolean = false, mediaStoreId: Long = 101) =
        SongFileRequestData(mediaStoreId, songId = 7, title = name, nameWithoutExtension = name, treeUri = treeUri, withEqualizer = withEqualizer)

    private fun start(request: SongFileRequestData = request()) = ask { bridge.start(request) }

    private fun problemOf(call: suspend () -> Any?) = assertThrows(BridgeError::class.java) { ask(call) }.details

    private val saves get() = kit.calls.filter { it != "clean up" }

    @Test
    fun `a song of a kind that can't be saved keeps its own type`() {
        phone.plan = SongFilePlan(problem = SongFileProblem.NOT_SUPPORTED)
        phone.facts = SongFileFacts("Song.WMA", 7_000)
        val plan = ask { bridge.plan(101, null) }
        assertEquals("wma", plan.extension)
        assertEquals(SongFileProblemData.NOT_SUPPORTED, plan.problem)
    }

    @Test
    fun `a song without a length is expected to be as large as it is`() {
        phone.plan = phone.plan.copy(lengthMs = null, bytes = null)
        assertEquals(7_000L, ask { bridge.plan(101, null) }.expectedBytes)
    }

    @Test
    fun `Music and Suzu that can't be written to is a problem of the plan, not of the names`() {
        phone.musicSuzu = null
        val plan = ask { bridge.plan(101, null) }
        assertEquals("mp3" to SongFileProblemData.FOLDER_UNAVAILABLE, plan.extension to plan.problem)
        assertEquals(emptyList<String>(), ask { bridge.namesIn(null) })
        assertEquals(SongFileProblemData.FOLDER_UNAVAILABLE, problemOf { bridge.start(request()) })
        assertEquals(emptyList<String>(), saves)
    }

    @Test
    fun `a picked folder that is gone is a problem of both`() {
        assertEquals(listOf("Live.mp3"), ask { bridge.namesIn(LIVE) })
        phone.picked = FakeTarget(emptyList(), isThere = false)
        assertEquals(SongFileProblemData.FOLDER_UNAVAILABLE, ask { bridge.plan(101, LIVE) }.problem)
        assertEquals(SongFileProblemData.FOLDER_UNAVAILABLE, problemOf { bridge.namesIn(LIVE) })
    }

    @Test
    fun `the sound is taken once, with the equalizer only when asked for`() {
        assertTrue(start(request(withEqualizer = true)))
        assertEquals(listOf(true), phone.sounds)
        assertFalse("Another save runs", start())
        assertEquals(listOf(true), phone.sounds)
        kit.run()
        assertEquals(listOf("save Mine.mp3"), saves)
    }

    @Test
    fun `every step is told, and the end once with its file`() {
        kit.work = { _, onProgress ->
            for (percent in listOf(null, 95)) {
                onProgress(percent)
                idle()
            }
            SongFileJobsKit.saved()
        }
        start(request(treeUri = LIVE, withEqualizer = true))
        idle()
        kit.run()
        idle()
        assertEquals(listOf(0L, null, 95L, 100L), told.map { it.percent })
        assertEquals(listOf(true, true, true, false), told.map { it.isRunning })
        val end = told.last()
        assertEquals(listOf(70L, 5_000L, true), listOf(end.savedMediaStoreId, end.savedBytes, end.hasEqualizer))
        assertEquals(ExportFolder(LIVE, "primary", "Music/Live", "Live"), end.folder)
        assertEquals("the name it has, not the one asked for", MakerKit.NAME, end.fileName)
    }

    @Test
    fun `cancel answers after the last status, also for two that end alike`() {
        repeat(2) { round ->
            start()
            ask { bridge.cancel() }
            val ends = told.filterNot { it.isRunning }
            assertEquals(round + 1, ends.size)
            assertFalse(told.last().isRunning)
            assertNull(told.last().problem)
        }
        idle()
        assertEquals(2, told.count { !it.isRunning })
    }

    @Test
    fun `a screen opened again gets the running save, and its end until that was seen`() {
        start()
        idle()
        bridge.close()
        val next = ArrayList<SongFileStatusData>()
        val second = open(next)
        assertEquals("Mine.mp3", ask { second.getStatus() }?.fileName)
        kit.run()
        idle()
        assertEquals(1, next.count { !it.isRunning })
        assertNull(ask { second.getStatus() })
        second.close()

        // That screen may have gone before the user saw its message.
        val third = ArrayList<SongFileStatusData>()
        val thirdBridge = open(third)
        idle()
        assertEquals(listOf(false to 100L), third.map { it.isRunning to it.percent })
        ask { thirdBridge.closed() }
        thirdBridge.close()

        val late = ArrayList<SongFileStatusData>()
        ask { open(late).getStatus() }
        assertEquals(emptyList<SongFileStatusData>(), late)
    }

    /** The user left with Back, and the save ended without the app's screen. */
    @Test
    fun `an end that came without a screen is told once, when Flutter asks`() {
        start()
        idle()
        bridge.close()
        kit.run()
        idle()
        assertEquals(0, told.count { !it.isRunning })

        var isListening = false
        val next = ArrayList<SongFileStatusData>()
        val second = SongFileBridge(kit.jobs, phone) { if (isListening) next += it else throw BridgeError("channel-error", "nobody") }
        idle()
        isListening = true
        assertNull(ask { second.getStatus() })
        assertEquals(listOf(false to 100L), next.map { it.isRunning to it.percent })
        ask { second.getStatus() }
        assertEquals(1, next.size)
    }

    /** Suzu was swiped away before the message showed; the finished copy still waits for Try again. */
    @Test
    fun `a failure that was told but not seen is told again, and its finished file is kept`() {
        kit.work = { _, _ -> SongFileJobsKit.failed(MADE) }
        start()
        kit.run()
        idle()
        assertEquals(SongFileProblemData.NO_SPACE, told.last().problem)
        bridge.close()

        val next = ArrayList<SongFileStatusData>()
        val second = open(next)
        ask { second.getStatus() }
        assertEquals(listOf(SongFileProblemData.NO_SPACE), next.map { it.problem })
        ask { second.start(request("Other")) }
        kit.run()
        assertEquals("copy Other.mp3", saves.last())
    }

    @Test
    fun `a save cancelled in the notification without a screen is no news`() {
        start()
        idle()
        bridge.close()
        kit.jobs.cancel()
        val next = ArrayList<SongFileStatusData>()
        ask { open(next).getStatus() }
        assertEquals(emptyList<SongFileStatusData>(), next)
    }

    @Test
    fun `after a failed save, a sound that changed meanwhile is made anew`() {
        val slowed = MakerKit.PLAIN.copy(playback = PlaybackParameters(0.8f))
        kit.work = { _, _ -> SongFileJobsKit.failed(MADE) }
        phone.now = slowed
        start()
        kit.run()
        idle()
        phone.now = MakerKit.PLAIN
        start()
        kit.run()
        idle()
        start()
        kit.run()
        assertEquals(listOf("save Mine.mp3", "save Mine.mp3", "copy Mine.mp3"), saves.filter { !it.startsWith("forget") })
    }

    @Test
    fun `the same request after a failed save only copies the finished file`() {
        kit.work = { _, _ -> SongFileJobsKit.failed(MADE) }
        start()
        kit.run()
        idle()
        assertEquals(SongFileProblemData.NO_SPACE, told.last().problem)
        start(request(name = "Other", treeUri = LIVE))
        kit.run()
        assertEquals(listOf("save Mine.mp3", "copy Other.mp3"), saves)
    }

    @Test
    fun `another song, equalizer or kind, or no finished file, is saved anew`() {
        fun failThenStart(made: Boolean = true, next: SongFileRequestData = request(), kind: SongFileKind = SongFileKind.MP3): String {
            phone.plan = phone.plan.copy(kind = SongFileKind.MP3)
            kit.work = { _, _ -> SongFileJobsKit.failed(if (made) MADE else null) }
            start()
            kit.run()
            phone.plan = phone.plan.copy(kind = kind)
            kit.work = { _, _ -> SongFileOutcome.Cancelled }
            start(next)
            kit.run()
            return saves.last { !it.startsWith("forget") }
        }
        assertEquals("save Next.mp3", failThenStart(next = request("Next", mediaStoreId = 102)))
        assertEquals("save Next.mp3", failThenStart(next = request("Next", withEqualizer = true)))
        assertEquals("save Next.wav", failThenStart(next = request("Next"), kind = SongFileKind.WAV))
        assertEquals("save Next.mp3", failThenStart(made = false, next = request("Next")))
    }

    @Test
    fun `closed gives up the finished file of a failed save`() {
        kit.work = { _, _ -> SongFileJobsKit.failed(MADE) }
        start()
        kit.run()
        ask { bridge.closed() }
        assertTrue(saves.any { it.startsWith("forget") })
        start()
        kit.run()
        assertEquals("save Mine.mp3", saves.last())
    }

    private companion object {
        const val LIVE = "content://com.android.externalstorage.documents/tree/primary%3AMusic%2FLive"
        const val GIVE_UP_NS = 5_000_000_000L
    }
}
