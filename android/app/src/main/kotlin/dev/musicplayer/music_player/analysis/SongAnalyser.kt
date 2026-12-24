package dev.musicplayer.music_player.analysis

import android.net.Uri
import java.util.concurrent.Callable
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executor
import java.util.concurrent.Future
import java.util.concurrent.FutureTask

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

/** One song's AI tags. */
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
 * log-mel → EffNet per patch → heads averaged over patches (the reference is
 * the private research's version, which matched the computer's tags on 20 of 20 songs).
 * The log-mel streams into [PatchTagger], which holds at most 10 minutes of it, so memory does not
 * grow with the song's length.
 * Then, as tag.py does, the sung language (Whisper on the middle 30 s, only for songs the voice head
 * calls sung) and BPM and key, and the EBU R128 loudness of all channels (measured while decoding,
 * so it costs no second decode; BPM/key uses it too, to tell silence). A fill-in works out only some
 * parts, decoding the song once; one that needs only loudness or BPM/key never loads EffNet or Whisper.
 *
 * BPM/key starts as soon as its window is ready (right after the decode) on [tempoKeyExecutor], so it
 * runs alongside EffNet and Whisper; without one it runs on the calling thread before them. Either
 * way at most one BPM/key window is in use: [analyse] waits for it before returning, and frees it on every way out.
 */
class SongAnalyser(
    private val decoder: AudioDecoder,
    private val models: Lazy<PatchModels>,
    private val languageDetector: LanguageDetector = NoLanguageDetector,
    private val tempoKeyDetector: TempoKeyDetector = NoTempoKeyDetector,
    private val tempoKeyExecutor: Executor? = null,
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
        val windows = ArrayList<MiddleWindow>(2)
        try {
            return analyse(uri, wantsTags, wantsLanguage, wantsTempoKey, wantsLoudness, windows)
        } finally {
            // Most are closed by now: the BPM/key run closes its own as soon as it has the answer.
            windows.forEach { it.close() }
        }
    }

    /** Puts each window it opens into [windows], for the caller to close. No BPM/key run is left when it returns. */
    private fun analyse(
        uri: Uri,
        wantsTags: Boolean,
        wantsLanguage: Boolean,
        wantsTempoKey: Boolean,
        wantsLoudness: Boolean,
        windows: MutableList<MiddleWindow>,
    ): AnalysedSong {
        fun openWindow(sampleRate: Int, frames: Long?): MiddleWindow =
            MiddleWindow(sampleRate, frames) { tempoKeyDetector.openSound(sampleRate, it) }.also { windows.add(it) }

        val clock = Stopwatch()
        var resampler: LinearResampler? = null
        var mel: MelSpectrogram.Stream? = null
        var tagger: PatchTagger? = null
        var clipKeeper: LanguageClip.Keeper? = null
        var window: MiddleWindow? = null
        var resampleNs = 0L
        var meter: R128Loudness? = null
        var meterChannels = 0
        var decodedRate = 0
        var loudnessNs = 0L
        // Neither the 16 kHz audio nor its log-mel is ever held whole: the audio streams into the
        // log-mel and the middle language clip as it is made, and the log-mel into EffNet's patches
        // (a 30-minute song was 115 MB at 16 kHz; a 103-minute song's log-mel was 149 MB and ran
        // out of the phone's 256 MB heap).
        val sampleRate = decoder.decode(
            uri,
            onFormat = { format ->
                decodedRate = format.sampleRate
                if (wantsTags || wantsLanguage) {
                    val expected16k = format.expectedFrames?.let { LinearResampler.outputCount(it, format.sampleRate) }
                    if (wantsTags) {
                        val expectedFrames = expected16k?.let { MelSpectrogram.frameCount(it) }
                        val patches = PatchTagger(expectedFrames) { models.value }
                        tagger = patches
                        mel = MelSpectrogram.Stream(patches)
                    }
                    clipKeeper = if (wantsLanguage) LanguageClip.Keeper(expected16k) else null
                    resampler = LinearResampler(format.sampleRate, sink = teeOf(mel, clipKeeper))
                }
                if (wantsTempoKey) window = openWindow(format.sampleRate, format.expectedFrames)
            },
            onMono = { chunk, count ->
                val start = System.nanoTime()
                resampler?.push(chunk, count)
                resampleNs += System.nanoTime() - start
                window?.push(chunk, count)
            },
            onInterleaved = if (!wantsLoudness && !wantsTempoKey) null else { samples, frames, channels ->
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
        val finishStart = System.nanoTime()
        resampler?.finish()
        mel?.finish()
        val loudnessStart = System.nanoTime()
        // A song longer than the log-mel the tagger holds ran some EffNet batches inside the
        // resampler's pushes: that time is counted as EffNet's, not the decode's.
        val modelsNs = (tagger?.effnetNs ?: 0L) + (tagger?.headsNs ?: 0L)
        resampleNs += loudnessStart - finishStart - modelsNs
        val loudnessLufs = meter?.integratedLufs()
        loudnessNs += System.nanoTime() - loudnessStart
        val decodeMs = clock.lapMs() - (resampleNs + loudnessNs + modelsNs) / NANOS_PER_MS
        val samples16k = resampler?.outputCount ?: 0L
        val patchTagger = tagger
        // A window that is already complete goes to BPM/key now, alongside EffNet and Whisper.
        var tempoKeyRun = window?.takeIf { it.isComplete }?.let { startTempoKey(it, loudnessLufs) }
        try {
            val tags = patchTagger?.let { tagsOf(it, samples16k, sampleRate, decodeMs, resampleNs, clock) }
            clock.lapMs()

            val isSung = tags?.hasVocals ?: true
            val failed = LinkedHashMap<SongPart, String>()
            val needsClip = wantsLanguage && isSung
            val needsWindow = window?.isComplete == false
            val again = if ((needsClip && clipKeeper?.clip() == null) || needsWindow) {
                // The declared length was missing or wrong: decode again, now knowing it.
                if (needsWindow) window.close()
                decodeAgain(uri, samples16k.takeIf { needsClip }, window?.receivedFrames?.takeIf { needsWindow }, ::openWindow)
            } else {
                null
            }
            if (tempoKeyRun == null) tempoKeyRun = again?.second?.let { startTempoKey(it, loudnessLufs) }
            val clip = if (needsClip) again?.first?.clip() ?: clipKeeper?.clip() else null
            clock.lapMs()
            val language = if (needsClip) {
                part(SongPart.LANGUAGE, failed) { languageDetector.detect(checkNotNull(clip) { "No language clip" }) }
            } else {
                null
            }
            val languageMs = clock.lapMs()
            val tempoKey = tempoKeyRun?.let { awaitTempoKey(it) }
            tempoKeyRun = null
            tempoKey?.failure?.let { failed[SongPart.TEMPO_KEY] = it }
            val tempoKeyMs = tempoKey?.ms ?: 0L
            if (wantsLoudness && loudnessLufs == null) failed[SongPart.LOUDNESS] = EMPTY
            // A part that failed or came out empty keeps version 0: it is not done, and the song keeps
            // its old value. The job records it so it is not tried again until the app is updated.
            fun versionOf(part: SongPart, wanted: Boolean, version: Int) = if (wanted && part !in failed) version else 0
            val extras = SongExtras(
                languageVersion = versionOf(SongPart.LANGUAGE, wantsLanguage, languageDetector.version),
                language = language,
                tempoKeyVersion = versionOf(SongPart.TEMPO_KEY, wantsTempoKey, tempoKeyDetector.version),
                tempoKey = tempoKey?.value,
                loudnessVersion = versionOf(SongPart.LOUDNESS, wantsLoudness, R128Loudness.VERSION),
                loudnessLufs = loudnessLufs.takeIf { wantsLoudness },
            )
            return AnalysedSong(
                tags,
                extras,
                extrasMs = languageMs + tempoKeyMs,
                tempoKeyMs = tempoKeyMs,
                loudnessMs = loudnessNs / NANOS_PER_MS,
                decodeMs = decodeMs,
                failedParts = failed,
            )
        } finally {
            // A song that failed (too short, NaN tags) still waits for its BPM/key run, so the next
            // song's window is never held beside this one.
            tempoKeyRun?.let { runCatching { awaitTempoKey(it) } }
        }
    }

    /** A detector's answer, why it failed or came out empty (null when it did not), and its own time. */
    private class TimedPart<T : Any>(val value: T?, val failure: String?, val ms: Long)

    /**
     * Runs BPM/key on [tempoKeyExecutor], or now on this thread when there is none, and frees the window. Silence gives
     * an empty answer.
     */
    private fun startTempoKey(window: MiddleWindow, loudnessLufs: Double?): Future<TimedPart<TempoKey>> {
        val task = FutureTask(
            Callable {
                val start = System.nanoTime()
                val failed = HashMap<SongPart, String>(1)
                val value = part(SongPart.TEMPO_KEY, failed) {
                    window.use { it.detect() }?.takeIf { it.isUsable(loudnessLufs) }
                }
                TimedPart(value, failed[SongPart.TEMPO_KEY], (System.nanoTime() - start) / NANOS_PER_MS)
            },
        )
        tempoKeyExecutor?.execute(task) ?: task.run()
        return task
    }

    /** The BPM/key answer; an error that [part] does not catch is thrown here as itself. */
    private fun awaitTempoKey(run: Future<TimedPart<TempoKey>>): TimedPart<TempoKey> = try {
        run.get()
    } catch (e: ExecutionException) {
        throw e.cause ?: e
    }

    /** Both sinks, when there are two. */
    private fun teeOf(first: FloatSink?, second: FloatSink?): FloatSink? = when {
        first == null -> second
        second == null -> first
        else -> FloatSink { samples, count ->
            first.accept(samples, count)
            second.accept(samples, count)
        }
    }

    /**
     * A second decode for a song whose declared length was missing or wrong: keeps the language
     * clip of a song of [samples16k] (when not null) and the BPM/key window of a song of
     * [frames] (when not null), now that the real length is known.
     */
    private fun decodeAgain(
        uri: Uri,
        samples16k: Long?,
        frames: Long?,
        openWindow: (sampleRate: Int, frames: Long?) -> MiddleWindow,
    ): Pair<LanguageClip.Keeper?, MiddleWindow?> {
        val keeper = samples16k?.let { LanguageClip.Keeper(it, marginSeconds = 0) }
        var resampler: LinearResampler? = null
        var window: MiddleWindow? = null
        decoder.decode(
            uri,
            onFormat = { format ->
                if (keeper != null) resampler = LinearResampler(format.sampleRate, sink = keeper)
                if (frames != null) window = openWindow(format.sampleRate, frames)
            },
            onMono = { chunk, count ->
                resampler?.push(chunk, count)
                window?.push(chunk, count)
            },
        )
        resampler?.finish()
        return keeper to window
    }

    /**
     * Runs one detector. Its failure (a native error, out of memory) or empty answer only costs
     * that part: it goes into [failed] with the reason, and the other parts are still saved.
     */
    private fun <T : Any> part(part: SongPart, failed: MutableMap<SongPart, String>, detect: () -> T?): T? {
        val value = try {
            detect()
        } catch (e: RuntimeException) {
            failed[part] = "${e.javaClass.simpleName} ${e.message}"
            return null
        } catch (e: OutOfMemoryError) {
            failed[part] = "${e.javaClass.simpleName} ${e.message}"
            return null
        }
        if (value == null) failed[part] = EMPTY
        return value
    }

    private fun tagsOf(
        tagger: PatchTagger,
        samples16k: Long,
        sampleRate: Int,
        decodeMs: Long,
        resampleNs: Long,
        clock: Stopwatch,
    ): SongAnalysis {
        val resampleMelMs = clock.lapMs() + resampleNs / NANOS_PER_MS
        val patchTags = tagger.finish()
            ?: throw SongTooShortException("The song is shorter than one analysis window")
        val analysis = toAnalysis(
            models.value,
            patchTags.embedding,
            patchTags.scores,
            sampleRate,
            samples16k * MS_PER_SECOND / LinearResampler.OUTPUT_RATE,
            patchTags.patchCount,
            AnalysisTimings(
                decodeMs,
                resampleMelMs,
                tagger.effnetNs / NANOS_PER_MS,
                tagger.headsNs / NANOS_PER_MS,
            ),
        )
        if (!analysis.hasOnlyFiniteValues()) throw NonFiniteAnalysisException("The models gave NaN or infinite values")
        return analysis
    }

    private fun toAnalysis(
        models: PatchModels,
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
        const val EMPTY = "no result"
    }
}
