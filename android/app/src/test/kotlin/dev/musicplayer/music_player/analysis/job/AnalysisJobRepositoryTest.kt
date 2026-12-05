package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.AnalysisTimings
import dev.musicplayer.music_player.analysis.SongAnalysis
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class AnalysisJobRepositoryTest {
    @get:Rule
    val folder = TemporaryFolder()

    private class MemoryStorage : AnalysisJobStorage {
        var saved = AnalysisJobState()
        override fun load() = saved
        override fun save(state: AnalysisJobState) {
            saved = state
        }
        override var scheduledWithCharging: Boolean? = null
    }

    private fun analysis() = SongAnalysis(
        embedding = FloatArray(1280) { it / 1280f },
        styles = listOf("Pop---K-pop" to 0.61, "Electronic---House" to 0.2),
        hasVocals = true,
        voiceProbability = 0.9,
        danceability = 0.5,
        moodHappy = 0.1,
        moodSad = 0.2,
        moodRelaxed = 0.3,
        moodAggressive = 0.4,
        party = 0.7,
        acoustic = 0.05,
        electronic = 0.8,
        instrumentScores = mapOf("piano" to 0.97, "synthesizer" to 0.3),
        sampleRate = 44100,
        audioDurationMs = 240_000,
        patchCount = 120,
        timings = AnalysisTimings(6200, 300, 1200, 40),
    )

    @Test
    fun aSavedResultWaitsInTheInboxUntilConfirmedAndSurvivesARestart() {
        val storage = MemoryStorage()
        val inbox = AnalysisInbox(folder.newFolder("inbox"))
        val repository = AnalysisJobRepository(storage, inbox)
        repository.update { AnalysisJobPlan.add(it, listOf(11L, 12L), emptySet(), true) }

        repository.saveResult(11L, SongAnalysisCodec.encode(analysis()))

        assertEquals(listOf(12L), storage.saved.pending)
        assertEquals(1, repository.waitingResultCount.value)
        val restarted = AnalysisJobRepository(storage, inbox)
        assertEquals(1, restarted.waitingResultCount.value)
        assertEquals(listOf(12L), restarted.state.value.pending)
        val (id, bytes) = restarted.inbox.read(10).single()
        assertEquals(11L, id)
        restarted.confirmResults(listOf(11L))
        assertEquals(0, restarted.waitingResultCount.value)
    }

    @Test
    fun theCodecKeepsEveryValue() {
        val original = analysis()
        val copy = SongAnalysisCodec.decode(SongAnalysisCodec.encode(original))
        assertArrayEquals(original.embedding, copy.embedding, 0f)
        assertEquals(original.styles, copy.styles)
        assertEquals(original.instrumentScores, copy.instrumentScores)
        assertEquals(original.party, copy.party, 0.0)
        assertEquals(original.moodAggressive, copy.moodAggressive, 0.0)
        assertEquals(original.hasVocals, copy.hasVocals)
        assertEquals(original.timings, copy.timings)
        assertEquals(original.patchCount, copy.patchCount)
    }

    @Test(expected = IllegalArgumentException::class)
    fun theCodecRefusesAnotherFormatVersion() {
        val bytes = SongAnalysisCodec.encode(analysis())
        bytes[3] = 99
        SongAnalysisCodec.decode(bytes)
    }
}
