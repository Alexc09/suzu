package dev.musicplayer.music_player.analysis

import android.net.Uri

/** The song is too short for one EffNet patch (128 frames, about 2 s). */
class SongTooShortException(message: String) : Exception(message)

/** The models gave a value that is not a finite number (NaN or infinity), so the tags would be wrong. */
class NonFiniteAnalysisException(message: String) : Exception(message)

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
) {
    /** Every embedding value and score is a finite number. */
    fun hasOnlyFiniteValues(): Boolean =
        embedding.all { it.isFinite() } &&
            styles.all { it.second.isFinite() } &&
            instrumentScores.values.all { it.isFinite() } &&
            listOf(
                voiceProbability, danceability, moodHappy, moodSad, moodRelaxed, moodAggressive,
                party, acoustic, electronic,
            ).all { it.isFinite() }
}

/**
 * Turns one song into its AI tags: platform decode → mono → Essentia's linear resample to 16 kHz →
 * log-mel → EffNet per patch → heads averaged over patches (the reference is music-lora
 * research/on-phone-tagging/run_effnet.py, which matched the computer's tags on 20 of 20 songs).
 * Then, as tag.py does, the sung language (Whisper on the middle 30 s, only for songs the voice head
 * calls sung) and BPM and key, and the EBU R128 loudness of all channels (measured while decoding,
 * so it costs no second decode). A fill-in works out only some parts, decoding the song once; one
 * that needs only loudness or BPM/key never loads EffNet or Whisper.
 */
class SongAnalyser(
    private val decoder: AudioDecoder,
    private val models: Lazy<EssentiaModels>,
    private val languageDetector: LanguageDetector = NoLanguageDetector,
    private val tempoKeyDetector: TempoKeyDetector = NoTempoKeyDetector,
) {

    /** Only the tags (the developer smoke screen). */
    fun analyse(uri: Uri): SongAnalysis = analyse(uri, setOf(SongPart.TAGS)).tags!!

    /**
     * Works out [parts]. Without [SongPart.TAGS] (a fill-in), [SongPart.LANGUAGE] means the song is
     * known to be sung. A part whose detector has version 0 is skipped and keeps version 0.
     */
    fun analyse(uri: Uri, parts: Set<SongPart>): AnalysedSong {
        val wantsTags = SongPart.TAGS in parts
        val wantsLanguage = SongPart.LANGUAGE in parts && languageDetector.version > 0
        val wantsTempoKey = SongPart.TEMPO_KEY in parts && tempoKeyDetector.version > 0
        val wantsLoudness = SongPart.LOUDNESS in parts
        if (!wantsTags && !wantsLanguage && !wantsTempoKey && !wantsLoudness) {
            return AnalysedSong(null, SongExtras(), extrasMs = 0)
        }

        val clock = Stopwatch()
        var resampler: LinearResampler? = null
        var window: MiddleWindow? = null
        var resampleNs = 0L
        var meter: R128Loudness? = null
        var meterChannels = 0
        var decodedRate = 0
        var loudnessNs = 0L
        val sampleRate = decoder.decode(
            uri,
            onFormat = { format ->
                decodedRate = format.sampleRate
                if (wantsTags || wantsLanguage) resampler = LinearResampler(format.sampleRate)
                if (wantsTempoKey) window = MiddleWindow(format.sampleRate, format.expectedFrames)
            },
            onMono = { chunk, count ->
                val start = System.nanoTime()
                resampler?.push(chunk, count)
                resampleNs += System.nanoTime() - start
                window?.push(chunk, count)
            },
            onInterleaved = if (!wantsLoudness) null else { samples, frames, channels ->
                val start = System.nanoTime()
                val current = meter ?: R128Loudness(decodedRate, channels).also {
                    meter = it
                    meterChannels = channels
                }
                // A decoder that changes its channel count mid-song: the measurement can't be trusted.
                if (channels != meterChannels) current.markBroken() else current.push(samples, frames)
                loudnessNs += System.nanoTime() - start
            },
        )
        val loudnessStart = System.nanoTime()
        val loudnessLufs = meter?.integratedLufs()
        loudnessNs += System.nanoTime() - loudnessStart
        val decodeMs = clock.lapMs() - (resampleNs + loudnessNs) / NANOS_PER_MS
        val audio = resampler?.output()
        val tags = if (wantsTags) tagsOf(audio!!, sampleRate, decodeMs, resampleNs, clock) else null
        clock.lapMs()

        val isSung = tags?.hasVocals ?: true
        val language = if (wantsLanguage && isSung) languageDetector.detect(LanguageClip.middle(audio!!)) else null
        val languageMs = clock.lapMs()
        val tempoKey = window?.let { tempoKeyDetector.detect(it.samples(), sampleRate) }
        val tempoKeyMs = clock.lapMs()
        val extras = SongExtras(
            languageVersion = if (wantsLanguage) languageDetector.version else 0,
            language = language,
            tempoKeyVersion = if (wantsTempoKey) tempoKeyDetector.version else 0,
            tempoKey = tempoKey,
            loudnessVersion = if (wantsLoudness) R128Loudness.VERSION else 0,
            loudnessLufs = loudnessLufs,
        )
        return AnalysedSong(
            tags,
            extras,
            extrasMs = languageMs + tempoKeyMs,
            tempoKeyMs = tempoKeyMs,
            loudnessMs = loudnessNs / NANOS_PER_MS,
        )
    }

    private fun tagsOf(audio: FloatArray, sampleRate: Int, decodeMs: Long, resampleNs: Long, clock: Stopwatch): SongAnalysis {
        val mel = MelSpectrogram.compute(audio)
        val patchStarts = MelPatches.starts(mel.size / MelSpectrogram.BANDS)
        if (patchStarts.isEmpty()) throw SongTooShortException("The song is shorter than one analysis window")
        val resampleMelMs = clock.lapMs() + resampleNs / NANOS_PER_MS
        val essentia = models.value
        val patchEmbeddings = essentia.embed(mel, patchStarts)
        val effnetMs = clock.lapMs()
        val scores = essentia.classify(patchEmbeddings, patchStarts.size)
        val headsMs = clock.lapMs()
        val analysis = toAnalysis(
            essentia,
            meanEmbedding(patchEmbeddings, patchStarts.size),
            scores,
            sampleRate,
            audio.size * MS_PER_SECOND / LinearResampler.OUTPUT_RATE,
            patchStarts.size,
            AnalysisTimings(decodeMs, resampleMelMs, effnetMs, headsMs),
        )
        if (!analysis.hasOnlyFiniteValues()) throw NonFiniteAnalysisException("The models gave NaN or infinite values")
        return analysis
    }

    private fun toAnalysis(
        models: EssentiaModels,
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
