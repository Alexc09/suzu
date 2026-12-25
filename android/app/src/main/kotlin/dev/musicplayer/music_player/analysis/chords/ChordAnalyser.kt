package dev.musicplayer.music_player.analysis.chords

import android.net.Uri
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.io.Closeable
import java.util.concurrent.CancellationException
import kotlin.math.sqrt

/** What is already known about a song whose work was stopped by Android, so it does not start from zero. */
class UnfinishedSong {
    internal var rhythm: SongRhythm? = null
    internal var detailed: DetailedChords? = null
    internal var songMs = 0L

    /** The song's file changed since: this, and chords that are worked out with it, are of the old file. */
    @Volatile
    var isOutdated = false
        internal set
}

/**
 * Finds one song's chords. Everything streams from the decoder and is done in pieces, so a song's length costs almost no
 * memory: at most one piece of sound for the beats, in native memory ([SongBeats]), or one piece of results
 * ([DetailedChords]), and under 2 MB for each hour (the beats and chords themselves). LongChordsMemoryTest measures it.
 */
class ChordAnalyser(
    private val decoder: AudioDecoder,
    private val beatFinder: BeatFinder,
    private val detailedModel: DetailedModel,
    /** Opens the Fast network; throws [ModelsMissingException] without its file. */
    private val openFast: () -> ChordNetwork,
) {
    /**
     * [onProgress] gets 0..1; [isCancelled] is asked often, and stops the work with a [CancellationException]. Detailed
     * chords then go on from [unfinished] when it is given again.
     */
    fun analyse(
        uri: Uri,
        model: ChordModel,
        unfinished: UnfinishedSong = UnfinishedSong(),
        onProgress: (Double) -> Unit,
        isCancelled: () -> Boolean,
    ): SongChords {
        val run = Run(uri, onProgress, isCancelled)
        try {
            return when (model) {
                ChordModel.FAST -> run.fast()
                ChordModel.DETAILED -> run.detailed(unfinished)
            }
        } catch (e: Exception) {
            // The decoder wraps what its callbacks throw.
            if (isCancelled()) throw CancellationException("Cancelled")
            throw run.networkFailure ?: e
        }
    }

    private inner class Run(private val uri: Uri, private val onProgress: (Double) -> Unit, private val isCancelled: () -> Boolean) {
        /** The network failed while the decoder was sending sound: not the song's fault. */
        var networkFailure: Exception? = null
            private set

        private fun <T> noteFailure(listen: () -> T): T = try {
            listen()
        } catch (e: Exception) {
            networkFailure = e
            throw e
        }

        private fun stopIfCancelled() {
            if (isCancelled()) throw CancellationException("Cancelled")
        }

        fun fast(): SongChords {
            // First, so a missing file is known at once.
            val network = openFast()
            try {
                val chords = FastChords()
                val watched = ChordNetwork { window -> noteFailure { network.scores(window) } }
                val (rhythm, _) = listenForBeats(FAST_LISTEN_PART, chords::settle) { sound, count ->
                    chords.push(sound, count)
                    chords.listen(watched)
                }
                chords.finish()
                val found = chords.find(watched, rhythm.beats) { done ->
                    stopIfCancelled()
                    onProgress(FAST_LISTEN_PART + (1 - FAST_LISTEN_PART) * done)
                }
                val key = rhythm.key?.let(::parseKey)
                return SongChords(found, rhythm.beats.map(FastChords::millis), key?.first, key?.second ?: false)
            } finally {
                (network as? Closeable)?.close()
            }
        }

        /** The network must be told the beats around each window, so the song is decoded twice: for them, then for it. */
        fun detailed(unfinished: UnfinishedSong): SongChords {
            val tables = detailedModel.tables()
            val rhythm = unfinished.rhythm ?: findRhythm(unfinished, tables).also { unfinished.rhythm = it }
            val chords = unfinished.detailed!!
            val network = detailedModel.openNetwork()
            val found = try {
                listenInDetail(chords, network, unfinished.songMs)
            } finally {
                (network as? Closeable)?.close()
            }
            return SongChords(found, rhythm.beats.map(FastChords::millis), rhythm.keyPitchClass, rhythm.isMinorKey)
        }

        private fun findRhythm(unfinished: UnfinishedSong, tables: TsumugiTables): SongRhythm {
            val notes = NoteTable(NoteTable.DOWNBEAT_HOP)
            val (found, sound) = listenForBeats(DETAILED_LISTEN_PART, notes::rememberBeats, notes::push)
            notes.finish()
            val key = found.key?.let(::parseKey)
            val rhythm = SongRhythm(found.beats, SongRhythm.guessDownbeats(found.beats, notes), key?.first, key?.second ?: false)
            val samples = (sound.frames * DetailedChords.SAMPLE_RATE + sound.sampleRate - 1) / sound.sampleRate
            unfinished.songMs = FastChords.millis(sound.frames.toDouble() / sound.sampleRate)
            unfinished.detailed = DetailedChords(rhythm, TsumugiDecoder(tables), samples)
            return rhythm
        }

        private fun listenInDetail(chords: DetailedChords, network: DetailedNetwork, songMs: Long): List<SongChord> {
            var sampleRate = 0
            var left: SincResampler? = null
            var right: SincResampler? = null
            var one = FloatArray(0)
            var isStereo = false
            val onWindow = {
                stopIfCancelled()
                onProgress(DETAILED_LISTEN_PART + (1 - DETAILED_LISTEN_PART) * chords.done * WINDOWS_PART)
            }
            val watched = DetailedNetwork { sound, beats, keys, into -> noteFailure { network.listen(sound, beats, keys, into) } }
            chords.restart()
            decoder.decode(
                uri,
                onFormat = { format ->
                    sampleRate = format.sampleRate
                    left = SincResampler(sampleRate, DetailedChords.SAMPLE_RATE, sink = chords::pushLeft)
                    right = SincResampler(sampleRate, DetailedChords.SAMPLE_RATE, sink = chords::pushRight)
                },
                onMono = { samples, count ->
                    if (!isStereo) {
                        left!!.push(samples, count)
                        right!!.push(samples, count)
                    }
                    stopIfCancelled()
                    chords.run(watched, onWindow)
                },
                // Comes before the same sound in mono, which is used for both sides when the song is not stereo.
                onInterleaved = { samples, frames, channels ->
                    isStereo = channels == 2
                    if (isStereo) {
                        if (one.size < frames) one = FloatArray(frames)
                        for ((side, resampler) in listOf(left!!, right!!).withIndex()) {
                            for (f in 0 until frames) one[f] = samples[2 * f + side]
                            resampler.push(one, frames)
                        }
                    }
                },
            )
            left!!.finish()
            right!!.finish()
            return chords.finish(watched, songMs, onWindow)
        }

        /**
         * Decodes the song, sends it as mono at [FastChords.SAMPLE_RATE] to [onSound], and finds its beats and key.
         * [onSettled]: as in [SongBeats].
         */
        private fun listenForBeats(part: Double, onSettled: (DoubleArray) -> Unit, onSound: (FloatArray, Int) -> Unit): Pair<BeatsAndKey, SoundLength> {
            var beats: SongBeats? = null
            var resampler: SincResampler? = null
            var sampleRate = 0
            var total = 0L
            var decoded = 0L
            var beatsDone = 0.0
            fun report() {
                if (total <= 0) return
                val done = minOf(1.0, decoded.toDouble() / total) * DECODE_SHARE + minOf(1.0, beatsDone / total) * (1 - DECODE_SHARE)
                onProgress(done * part)
            }
            try {
                decoder.decode(
                    uri,
                    onFormat = { format ->
                        total = format.expectedFrames ?: 0
                        beats = SongBeats(beatFinder, format.sampleRate, format.expectedFrames, onSettled = onSettled) { done ->
                            beatsDone = done
                            report()
                            !isCancelled()
                        }
                        sampleRate = format.sampleRate
                    },
                    onMono = { samples, count ->
                        stopIfCancelled()
                        beats!!.push(samples, count)
                        resampler!!.push(samples, count)
                        decoded += count
                        report()
                    },
                    // Comes before the same sound in mono.
                    onInterleaved = { _, _, channels ->
                        if (resampler == null) {
                            val gain = if (channels == 2) STEREO_GAIN else 1.0
                            resampler = SincResampler(sampleRate, FastChords.SAMPLE_RATE, gain) { samples, count -> onSound(samples, count) }
                        }
                    },
                )
                resampler!!.finish()
                total = decoded
                report()
                val found = beats!!.finish()
                stopIfCancelled()
                return found to SoundLength(decoded, sampleRate)
            } finally {
                // Stopped or failed halfway: the finder still has the sound.
                beats?.close()
            }
        }
    }

    private class SoundLength(val frames: Long, val sampleRate: Int)

    companion object {
        /**
         * How the time is shared between the steps, measured on an emulator: decoding and beats, and decoding of
         * the two. The Fast network listens while the song is decoded; only the song's last windows come after the beats.
         */
        private const val FAST_LISTEN_PART = 0.99
        private const val DETAILED_LISTEN_PART = 0.1
        private const val DECODE_SHARE = 1 / 3.0

        /** The decoder comes after the last window. */
        private const val WINDOWS_PART = 0.99

        /**
         * The network hears the level: at (L+R)/2, the decoder's mono, 3 to 7% of its answers differ from the ones
         * it was checked with, which were made from ffmpeg's mono, (L+R)/√2.
         */
        private val STEREO_GAIN = sqrt(2.0)
        private val PITCH_CLASSES = mapOf(
            "C" to 0, "C#" to 1, "Db" to 1, "D" to 2, "D#" to 3, "Eb" to 3, "E" to 4, "F" to 5, "F#" to 6, "Gb" to 6,
            "G" to 7, "G#" to 8, "Ab" to 8, "A" to 9, "A#" to 10, "Bb" to 10, "B" to 11,
        )

        /** "Eb major" → (3, false). */
        fun parseKey(key: String): Pair<Int, Boolean>? {
            val pitchClass = PITCH_CLASSES[key.substringBefore(' ')] ?: return null
            return pitchClass to (key.substringAfter(' ') == "minor")
        }
    }
}
