package dev.musicplayer.music_player.analysis.job

import android.content.Context
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class PrefsAnalysisJobStorageTest {
    private val context: Context = RuntimeEnvironment.getApplication()

    @Test
    fun bothSpeedsAreThereAfterARestart() {
        val state = AnalysisJobState(
            pending = listOf(1L, 2L),
            speeds = AnalysisSpeeds(appOpen = AnalysisSpeed(24_000, 720_000, 3), background = AnalysisSpeed(300_000, 960_000, 5)),
        )
        PrefsAnalysisJobStorage(context).save(state)
        assertEquals(state, PrefsAnalysisJobStorage(context).load())
    }

    @Test
    fun theSongAtWorkAndTheCountsOfBadSongsAreThereAfterARestart() {
        val state = AnalysisJobState(pending = listOf(1L), failed = setOf(3L), retryAtStart = setOf(3L), deaths = mapOf(1L to 1))
        val songAtWork = SongAtWork(1L, pid = 4321, startedAtMs = 1_700_000_000_000)
        PrefsAnalysisJobStorage(context).run {
            save(state)
            this.songAtWork = songAtWork
        }
        assertEquals(state, PrefsAnalysisJobStorage(context).load())
        assertEquals(songAtWork, PrefsAnalysisJobStorage(context).songAtWork)
        PrefsAnalysisJobStorage(context).songAtWork = null
        assertEquals(null, PrefsAnalysisJobStorage(context).songAtWork)
    }

    @Test
    fun aStateSavedByAnEarlierAppVersionKeepsItsQueueAndHasNoSpeeds() {
        context.getSharedPreferences("analysis_job", Context.MODE_PRIVATE).edit()
            .putString("pending", "7,8").putInt("doneCount", 1).putInt("totalCount", 3).commit()
        val loaded = PrefsAnalysisJobStorage(context).load()
        assertEquals(AnalysisJobState(pending = listOf(7L, 8L), doneCount = 1, totalCount = 3), loaded)
        assertEquals(AnalysisSpeeds(), loaded.speeds)
    }

    private fun file(name: String) = File(context.dataDir, "shared_prefs/$name.xml")

    @Test
    fun theNoteOfTheSongAtWorkLeavesTheQueueFileAlone() {
        for (songCount in listOf(650, 5_000, 20_000)) {
            val storage = PrefsAnalysisJobStorage(context)
            storage.save(AnalysisJobState(pending = List(songCount) { 1_000_000_000L + it }, totalCount = songCount))
            val queueFile = file("analysis_job")
            // A write puts a new file in place, so an old date stays only on a file nobody wrote.
            assertTrue(queueFile.setLastModified(LONG_AGO_MS))
            storage.songAtWork = SongAtWork(7L, pid = 4321, startedAtMs = 1_700_000_000_000)
            assertTrue(file("analysis_job_at_work").readText().contains("4321"))
            storage.songAtWork = null
            assertFalse(file("analysis_job_at_work").readText().contains("4321"))
            assertEquals(LONG_AGO_MS, queueFile.lastModified())
        }
    }

    private fun saveNoteOfAnEarlierVersion(songId: Long) {
        context.getSharedPreferences("analysis_job", Context.MODE_PRIVATE).edit()
            .putString("pending", "7,8")
            .putLong("atWorkSong", songId).putInt("atWorkPid", 4321).putLong("atWorkSince", 1_700_000_000_000).commit()
    }

    @Test
    fun aNoteSavedByAnEarlierAppVersionIsTakenOverOnce() {
        saveNoteOfAnEarlierVersion(songId = 7)
        repeat(2) {
            assertEquals(SongAtWork(7L, 4321, 1_700_000_000_000), PrefsAnalysisJobStorage(context).songAtWork)
        }
        assertFalse(file("analysis_job").readText().contains("atWork"))
        assertEquals(listOf(7L, 8L), PrefsAnalysisJobStorage(context).load().pending)
        PrefsAnalysisJobStorage(context).songAtWork = null
        assertEquals(null, PrefsAnalysisJobStorage(context).songAtWork)
    }

    /** The process ended between the two writes of the takeover, or the second one failed. */
    @Test
    fun anOldNoteNeverReplacesANewerOne() {
        val newer = SongAtWork(8L, pid = 5000, startedAtMs = 1_700_000_100_000)
        PrefsAnalysisJobStorage(context).songAtWork = newer
        saveNoteOfAnEarlierVersion(songId = 7)
        assertEquals(newer, PrefsAnalysisJobStorage(context).songAtWork)
        assertFalse(file("analysis_job").readText().contains("atWork"))
    }

    private companion object {
        const val LONG_AGO_MS = 1_000_000_000_000
    }
}
