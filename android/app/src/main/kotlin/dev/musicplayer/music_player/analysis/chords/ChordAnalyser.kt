package dev.musicplayer.music_player.analysis.chords

import android.net.Uri
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.io.Closeable
import java.util.concurrent.CancellationException
import kotlin.math.sqrt

/**
 * Finds one song's chords. Everything streams from the decoder, so a song's length costs little memory: about 100 MB
 * for an hour, plus one piece of sound for the beats ([SongBeats]).
 */
class ChordAnalyser(
    private val decoder: AudioDecoder,
    private val beatFinder: BeatFinder,
    /** Opens the Fast network; throws [ModelsMissingException] without its file. */
    private val openFast: () -> ChordNetwork,
) {
    /** [onProgress] gets 0..1; [isCancelled] is asked often, and stops the work with a [CancellationException]. */
    fun analyse(uri: Uri, model: ChordModel, onProgress: (Double) -> Unit, isCancelled: () -> Boolean): SongChords {
        if (model != ChordModel.FAST) throw ModelsMissingException("The model for detailed chords is not in this app")
        // First, so a missing file is known at once.
        val network = openFast()
        try {
            return analyse(uri, network, onProgress, isCancelled)
        } catch (e: Exception) {
            // The decoder wraps what its callbacks throw.
            if (isCancelled()) throw CancellationException("Cancelled")
            throw e
        } finally {
            (network as? Closeable)?.close()
        }
    }

    private fun analyse(uri: Uri, network: ChordNetwork, onProgress: (Double) -> Unit, isCancelled: () -> Boolean): SongChords {
        fun stopIfCancelled() {
            if (isCancelled()) throw CancellationException("Cancelled")
        }

        val chords = FastChords()
        var beats: SongBeats? = null
        var resampler: SincResampler? = null
        var sampleRate = 0
        var total = 0L
        var decoded = 0L
        var beatsDone = 0.0
        fun report() {
            if (total > 0) onProgress(minOf(1.0, decoded.toDouble() / total) * DECODE_PART + minOf(1.0, beatsDone / total) * BEATS_PART)
        }
        decoder.decode(
            uri,
            onFormat = { format ->
                total = format.expectedFrames ?: 0
                beats = SongBeats(beatFinder, format.sampleRate, format.expectedFrames) { done ->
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
                    resampler = SincResampler(sampleRate, FastChords.SAMPLE_RATE, gain) { samples, count -> chords.push(samples, count) }
                }
            },
        )
        resampler!!.finish()
        chords.finish()
        total = decoded
        report()
        val rhythm = beats!!.finish()
        stopIfCancelled()
        val found = chords.find(network, rhythm.beats) { done ->
            stopIfCancelled()
            onProgress(DECODE_PART + BEATS_PART + (1 - DECODE_PART - BEATS_PART) * done)
        }
        val key = rhythm.key?.let(::parseKey)
        return SongChords(found, rhythm.beats.map(FastChords::millis), key?.first, key?.second ?: false)
    }

    companion object {
        /** How the time is shared between the steps, measured on an emulator. */
        private const val DECODE_PART = 0.3
        private const val BEATS_PART = 0.6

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
