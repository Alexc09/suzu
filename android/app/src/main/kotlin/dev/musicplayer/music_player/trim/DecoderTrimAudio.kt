package dev.musicplayer.music_player.trim

import android.net.Uri
import android.util.Log
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import java.io.File
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executors

/**
 * The trim page's decoding, on the analysis decoders ([AudioDecoder]: the in-app MP3 decoder,
 * MediaCodec for the rest): a song's waveform, and the decoded length of a cut copy. The waveform
 * of a song MediaCodec decodes is read in parts side by side ([PartDecoder]).
 */
class DecoderTrimAudio(
    private val decoder: AudioDecoder,
    private val parts: PartDecoder,
    private val partCount: Int = defaultPartCount(),
) : DecodedLength {

    /** The song's waveform. Throws [AudioDecodeException]. */
    fun waveform(uri: Uri): Waveform {
        val facts = parts.facts(uri)
        val durationUs = facts.durationUs
        if (facts.mime == MP3_MIME || durationUs == null || durationUs < MIN_PARTED_US || partCount < 2) {
            return wholeWaveform(uri)
        }
        return try {
            partedWaveform(uri, durationUs)
        } catch (e: AudioDecodeException) {
            Log.w(TAG, "Reading the song in parts failed; reading it from start to end", e)
            wholeWaveform(uri)
        }
    }

    private fun partedWaveform(uri: Uri, durationUs: Long): Waveform {
        val songParts = PlacedPeaks.partsOf(durationUs, partCount)
        val pool = Executors.newFixedThreadPool(songParts.size)
        val results = try {
            songParts.map { part -> pool.submit<Pair<PlacedPeaks, Int>> { decodePart(uri, part) } }
                .map { future ->
                    try {
                        future.get()
                    } catch (e: ExecutionException) {
                        throw e.cause as? AudioDecodeException ?: AudioDecodeException("A part failed: ${e.cause}", e.cause)
                    }
                }
        } finally {
            pool.shutdownNow()
        }
        val sampleRate = results.first().second
        if (results.any { it.second != sampleRate }) throw AudioDecodeException("The parts disagree on the sample rate")
        val peaks = results.first().first
        results.drop(1).forEach { peaks.merge(it.first) }
        val levels = peaks.levels()
        if (levels.isEmpty()) throw AudioDecodeException("The song has no sound")
        return Waveform(levels, peaks.framesPerBlock * MS_PER_SECOND.toDouble() / sampleRate)
    }

    /** One part's blocks and its sample rate. */
    private fun decodePart(uri: Uri, part: SongPart): Pair<PlacedPeaks, Int> {
        val peaks = PlacedPeaks(FRAMES_PER_BLOCK)
        var sampleRate = 0
        parts.decode(uri, part) { timeUs, samples, frames, channels, rate ->
            sampleRate = rate
            val fromFrame = part.startUs * rate / MICROS_PER_SECOND
            peaks.add(timeUs * rate / MICROS_PER_SECOND, samples, frames, channels, fromFrame)
        }
        if (sampleRate <= 0) throw AudioDecodeException("A part gave no sound")
        return peaks to sampleRate
    }

    private fun wholeWaveform(uri: Uri): Waveform {
        val peaks = WaveformPeaks()
        val sampleRate = decoder.decode(uri, onFormat = {}, onMono = { _, _ -> }, onInterleaved = peaks::add)
        val levels = peaks.levels()
        if (sampleRate <= 0 || levels.isEmpty()) throw AudioDecodeException("The song has no sound")
        return Waveform(levels, peaks.framesPerBlock * MS_PER_SECOND.toDouble() / sampleRate)
    }

    override fun durationMsOf(file: File): Long? {
        var frames = 0L
        return try {
            val sampleRate = decoder.decode(Uri.fromFile(file), onFormat = {}, onMono = { _, count -> frames += count })
            if (sampleRate <= 0 || frames == 0L) null else frames * MS_PER_SECOND / sampleRate
        } catch (e: AudioDecodeException) {
            null
        }
    }

    private companion object {
        const val TAG = "DecoderTrimAudio"
        const val MS_PER_SECOND = 1000L
        const val MICROS_PER_SECOND = 1_000_000L
        const val MP3_MIME = "audio/mpeg"

        /** As [WaveformPeaks]' blocks, so both ways give the same waveform. */
        const val FRAMES_PER_BLOCK = 1024

        /** Shorter songs read fast enough from start to end. */
        const val MIN_PARTED_US = 20_000_000L

        /** At most this many decoders side by side, so the phone keeps cores free for playing. */
        const val MAX_PARTS = 4

        fun defaultPartCount(): Int = Runtime.getRuntime().availableProcessors().coerceAtMost(MAX_PARTS)
    }
}
