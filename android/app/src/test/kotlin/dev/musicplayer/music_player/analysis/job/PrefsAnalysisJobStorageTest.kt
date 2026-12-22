package dev.musicplayer.music_player.analysis.job

import android.content.Context
import org.junit.Assert.assertEquals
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
}
