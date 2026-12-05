package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SongAnalysisFiniteTest {
    private fun analysis(
        embedding: FloatArray = FloatArray(EssentiaModels.EMBEDDING_SIZE) { it / 1280f },
        styleScore: Double = 0.6,
        danceability: Double = 0.5,
        piano: Double = 0.97,
    ) = SongAnalysis(
        embedding = embedding,
        styles = listOf("Pop---K-pop" to styleScore),
        hasVocals = true,
        voiceProbability = 0.9,
        danceability = danceability,
        moodHappy = 0.1,
        moodSad = 0.2,
        moodRelaxed = 0.3,
        moodAggressive = 0.4,
        party = 0.7,
        acoustic = 0.05,
        electronic = 0.8,
        instrumentScores = mapOf("piano" to piano, "drums" to 0.2),
        sampleRate = 44100,
        audioDurationMs = 63_000,
        patchCount = 62,
        timings = AnalysisTimings(2875, 190, 583, 13),
    )

    @Test
    fun ordinaryTagsAreFinite() {
        assertTrue(analysis().hasOnlyFiniteValues())
    }

    @Test
    fun oneNaNOrInfinityAnywhereMakesTheTagsUnusable() {
        val nanEmbedding = FloatArray(EssentiaModels.EMBEDDING_SIZE).also { it[700] = Float.NaN }
        assertFalse(analysis(embedding = nanEmbedding).hasOnlyFiniteValues())
        assertFalse(analysis(styleScore = Double.NaN).hasOnlyFiniteValues())
        assertFalse(analysis(danceability = Double.POSITIVE_INFINITY).hasOnlyFiniteValues())
        assertFalse(analysis(piano = Double.NaN).hasOnlyFiniteValues())
    }
}
