package dev.musicplayer.music_player.analysis

import android.net.Uri

/** The song is too short for one EffNet patch (128 frames, about 2 s). */
class SongTooShortException(message: String) : Exception(message)

/** Where the time for one song went, in milliseconds. */
data class AnalysisTimings(
    val decodeMs: Long,
    val resampleMelMs: Long,
    val effnetMs: Long,
    val headsMs: Long,
)

/** One song's AI tags, the same values the computer's tagger saves (docs/saved-tags-format.md). */
class SongAnalysis(
    /** Mean of EffNet's per-patch embeddings. */
    val embedding: FloatArray,
    /** The best style guesses, best first ("Group---Style" Discogs labels). */
    val styles: List<Pair<String, Double>>,
    val hasVocals: Boolean,
    val voiceProbability: Double,
    val danceability: Double,
    val moodHappy: Double,
    val moodSad: Double,
    val moodRelaxed: Double,
    val moodAggressive: Double,
    val party: Double,
    val acoustic: Double,
    val electronic: Double,
    /** All 40 Jamendo instrument scores by label. */
    val instrumentScores: Map<String, Double>,
    val sampleRate: Int,
    /** Length of the 16 kHz audio. */
    val audioDurationMs: Long,
    val patchCount: Int,
    val timings: AnalysisTimings,
)

/**
 * Turns one song into its AI tags: platform decode → mono → Essentia's linear resample to 16 kHz →
 * log-mel → EffNet per patch → heads averaged over patches (the reference is music-lora
 * research/on-phone-tagging/run_effnet.py, which matched the computer's tags on 20 of 20 songs).
 */
class SongAnalyser(private val decoder: AudioDecoder, private val models: EssentiaModels) {

    fun analyse(uri: Uri): SongAnalysis {
        val clock = Stopwatch()
        var resampler: LinearResampler? = null
        var resampleNs = 0L
        val sampleRate = decoder.decode(
            uri,
            onRate = { rate -> resampler = LinearResampler(rate) },
            onMono = { chunk, count ->
                val start = System.nanoTime()
                resampler!!.push(chunk, count)
                resampleNs += System.nanoTime() - start
            },
        )
        val decodeMs = clock.lapMs() - resampleNs / NANOS_PER_MS
        val audio = resampler!!.output()
        val mel = MelSpectrogram.compute(audio)
        val patchStarts = MelPatches.starts(mel.size / MelSpectrogram.BANDS)
        if (patchStarts.isEmpty()) throw SongTooShortException("The song is shorter than one analysis window")
        val resampleMelMs = clock.lapMs() + resampleNs / NANOS_PER_MS
        val patchEmbeddings = models.embed(mel, patchStarts)
        val effnetMs = clock.lapMs()
        val scores = models.classify(patchEmbeddings, patchStarts.size)
        val headsMs = clock.lapMs()
        return toAnalysis(
            meanEmbedding(patchEmbeddings, patchStarts.size),
            scores,
            sampleRate,
            audio.size * MS_PER_SECOND / LinearResampler.OUTPUT_RATE,
            patchStarts.size,
            AnalysisTimings(decodeMs, resampleMelMs, effnetMs, headsMs),
        )
    }

    private fun toAnalysis(
        embedding: FloatArray,
        scores: Map<Head, DoubleArray>,
        sampleRate: Int,
        durationMs: Long,
        patchCount: Int,
        timings: AnalysisTimings,
    ): SongAnalysis {
        val labels = HeadLabels(models.classes, scores)
        val voice = labels.probability(Head.VOICE, VOICE_CLASS)
        val voiceScores = scores.getValue(Head.VOICE)
        val vocalClass = models.classes.getValue(Head.VOICE)[voiceScores.indices.maxBy { voiceScores[it] }]
        return SongAnalysis(
            embedding = embedding,
            styles = labels.top(Head.STYLES, STYLE_COUNT),
            hasVocals = vocalClass == VOICE_CLASS,
            voiceProbability = voice,
            danceability = labels.positive(Head.DANCEABILITY),
            moodHappy = labels.positive(Head.HAPPY),
            moodSad = labels.positive(Head.SAD),
            moodRelaxed = labels.positive(Head.RELAXED),
            moodAggressive = labels.positive(Head.AGGRESSIVE),
            party = labels.positive(Head.PARTY),
            acoustic = labels.positive(Head.ACOUSTIC),
            electronic = labels.positive(Head.ELECTRONIC),
            instrumentScores = labels.all(Head.INSTRUMENTS),
            sampleRate = sampleRate,
            audioDurationMs = durationMs,
            patchCount = patchCount,
            timings = timings,
        )
    }

    private fun meanEmbedding(patchEmbeddings: FloatArray, patchCount: Int): FloatArray {
        val size = EssentiaModels.EMBEDDING_SIZE
        val sum = DoubleArray(size)
        for (i in 0 until patchCount * size) sum[i % size] += patchEmbeddings[i].toDouble()
        return FloatArray(size) { (sum[it] / patchCount).toFloat() }
    }

    private class Stopwatch {
        private var last = System.nanoTime()
        fun lapMs(): Long {
            val now = System.nanoTime()
            val ms = (now - last) / NANOS_PER_MS
            last = now
            return ms
        }
    }

    private companion object {
        const val STYLE_COUNT = 3
        const val VOICE_CLASS = "voice"
        const val NANOS_PER_MS = 1_000_000L
        const val MS_PER_SECOND = 1000L
    }
}
