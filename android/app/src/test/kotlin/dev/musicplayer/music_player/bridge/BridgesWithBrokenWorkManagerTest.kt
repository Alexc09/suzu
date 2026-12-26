package dev.musicplayer.music_player.bridge

import android.app.Activity
import android.database.sqlite.SQLiteException
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsRepository
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.analysis.job.AnalysisJobScheduler
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.system.BrokenWorkManager
import io.flutter.plugin.common.BinaryMessenger
import java.nio.ByteBuffer
import java.util.concurrent.CopyOnWriteArrayList
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** The storage is full, so WorkManager can't open its database: nothing runs in the background, and the app says so. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class BridgesWithBrokenWorkManagerTest {
    @get:Rule
    val broken = BrokenWorkManager()

    private val activity = Robolectric.buildActivity(Activity::class.java).get()

    /** The channels on which Flutter was told something. */
    private val told = CopyOnWriteArrayList<String>()
    private val flutter = object : BinaryMessenger {
        override fun send(channel: String, message: ByteBuffer?) = Unit

        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) {
            told += channel
        }

        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) = Unit
    }

    @Test
    fun `an analysis that can't be scheduled leaves no song at work`() {
        val job = AnalysisJobRepository.get(activity)
        val bridge = AnalysisBridge(activity, AudioPermission(activity), AnalysisEvents(flutter))
        broken.waitUntil("status for Flutter") { told.any { "AnalysisEvents" in it } }
        assertFalse(runBlocking { AnalysisJobScheduler(activity, job).isRunning().first() })

        val before = job.state.value
        assertThrows(SQLiteException::class.java) { runBlocking { bridge.startJob(listOf(SONG), onlyWhileCharging = false) } }
        assertEquals(before, job.state.value)
        broken.assertNoCrash()
        bridge.release()
    }

    @Test
    fun `a chord run that can't be scheduled leaves no song at work`() {
        val run = LibraryChordsRepository.get(activity)
        run.update { it.copy(isAllowed = true) }
        val bridge = LibraryChordsBridge(activity, LibraryChordsEvents(flutter))
        broken.waitUntil("status for Flutter") { told.any { "LibraryChordsEvents" in it } }

        val before = run.state.value
        assertThrows(SQLiteException::class.java) {
            runBlocking { bridge.start(listOf(LibraryChordsSongData(SONG, 180_000)), ChordModelChoice.FAST, onlyWhileCharging = false) }
        }
        assertEquals(before, run.state.value)
        broken.assertNoCrash()
        bridge.close()
    }

    private companion object {
        const val SONG = 987_654L
    }
}
