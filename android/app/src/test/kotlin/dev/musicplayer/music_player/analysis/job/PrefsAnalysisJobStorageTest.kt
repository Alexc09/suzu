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
    fun aStateSavedByAnEarlierAppVersionKeepsItsQueueAndHasNoSpeeds() {
        context.getSharedPreferences("analysis_job", Context.MODE_PRIVATE).edit()
            .putString("pending", "7,8").putInt("doneCount", 1).putInt("totalCount", 3).commit()
        val loaded = PrefsAnalysisJobStorage(context).load()
        assertEquals(AnalysisJobState(pending = listOf(7L, 8L), doneCount = 1, totalCount = 3), loaded)
        assertEquals(AnalysisSpeeds(), loaded.speeds)
    }
}
