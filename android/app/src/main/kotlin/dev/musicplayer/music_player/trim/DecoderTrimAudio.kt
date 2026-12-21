package dev.musicplayer.music_player.trim

import android.net.Uri
import android.os.SystemClock
import android.util.Log
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import java.io.File
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executors

/**
 * The trim page's decoding, on the analysis decoders ([AudioDecoder]: the in-app MP3 decoder,
 * MediaCodec for the rest): a song's waveform, and the decoded length of a cut copy. A song
 * MediaCodec decodes is read in parts side by side ([PartDecoder]), for the waveform and for the
 * length alike; the parts' frame counts add up to a read from start to end ([PartFrames]).
 */
class DecoderTrimAudio(
    private val decoder: AudioDecoder,
    private val parts: PartDecoder,
    private val cores: Int = Runtime.getRuntime().availableProcessors(),
) : DecodedLength {
    @Volatile
    private var decoderCount = cores.coerceAtMost(DEFAULT_MAX_DECODERS)

    /** Up to [perCore] decoders per core of the phone, and at most [max], read one song. */
    fun useDecoders(perCore: Int, max: Int) {
        decoderCount = (cores * perCore).coerceIn(1, max.coerceAtLeast(1))
    }

    /** The song's waveform. Throws [AudioDecodeException]. */
    fun waveform(uri: Uri): Waveform {
        val startedAt = SystemClock.elapsedRealtime()
        val song = read(uri, withPeaks = true)
        val levels = song.peaks.levels()
        if (levels.isEmpty()) throw AudioDecodeException("The song has no sound")
        Log.i(TAG, "Waveform read in ${SystemClock.elapsedRealtime() - startedAt} ms (${song.how})")
        return Waveform(levels, song.framesPerBlock * MS_PER_SECOND.toDouble() / song.sampleRate, song.durationMs)
    }

    override fun durationMsOf(file: File): Long? {
        val startedAt = SystemClock.elapsedRealtime()
        return try {
            read(Uri.fromFile(file), withPeaks = false).durationMs.also {
                Log.i(TAG, "Length check read in ${SystemClock.elapsedRealtime() - startedAt} ms")
            }
        } catch (e: AudioDecodeException) {
            null
        }
    }

    /** What a read gave: the waveform's blocks and the decoded frames. */
    private class ReadSong(
        val peaks: SongPeaks,
        val framesPerBlock: Int,
        val frames: Long,
        val sampleRate: Int,
        val how: String,
    ) {
        val durationMs get() = frames * MS_PER_SECOND / sampleRate
    }

    /** [WaveformPeaks] or [PlacedPeaks]: their levels are the same. */
    private fun interface SongPeaks {
        fun levels(): ByteArray
    }

    /**
     * Without [withPeaks] a read only counts frames, and its peaks stay empty. Throws
     * [AudioDecodeException].
     */
    private fun read(uri: Uri, withPeaks: Boolean): ReadSong {
        val facts = try {
            parts.facts(uri)
        } catch (e: AudioDecodeException) {
            return readWhole(uri, withPeaks) // the in-app MP3 decoder may still read it
        }
        val durationUs = facts.durationUs
        if (facts.mime == MP3_MIME || durationUs == null || durationUs < MIN_PARTED_US || decoderCount < 2) {
            return readWhole(uri, withPeaks)
        }
        // Fewer decoders when Android can't give that many at once, then one read from start to end.
        var count = decoderCount
        while (count >= 2) {
            try {
                return readInParts(uri, durationUs, withPeaks, count)
            } catch (e: AudioDecodeException) {
                Log.w(TAG, "Reading the song in $count parts failed: ${e.message}")
            }
            count /= 2
        }
        return readWhole(uri, withPeaks)
    }

    private fun readInParts(uri: Uri, durationUs: Long, withPeaks: Boolean, count: Int): ReadSong {
        val songParts = PlacedPeaks.partsOf(durationUs, count)
        val pool = Executors.newFixedThreadPool(songParts.size)
        val results = try {
            songParts.map { part -> pool.submit<PartRead> { readPart(uri, part, withPeaks) } }
                .map { future ->
                    try {
                        future.get()
                    } catch (e: ExecutionException) {
                        throw e.cause as? AudioDecodeException ?: AudioDecodeException("A part failed: ${e.cause}", e.cause)
                    }
                }
        } finally {
            pool.shutdownNow() // stops the other parts' decoders when one failed
        }
        val heard = results.filter { it.sampleRate > 0 }
        val sampleRate = heard.firstOrNull()?.sampleRate ?: throw AudioDecodeException("The song has no sound")
        if (heard.any { it.sampleRate != sampleRate }) throw AudioDecodeException("The parts disagree on the sample rate")
        val frames = PartFrames.total(results.map { it.frames })
        val peaks = heard.first().peaks
        heard.drop(1).forEach { peaks.merge(it.peaks) }
        return ReadSong(peaks::levels, peaks.framesPerBlock, frames, sampleRate, "${songParts.size} parts")
    }

    /** One part's blocks, frames and sample rate (0: the part gave no sound). */
    private class PartRead(val peaks: PlacedPeaks, val frames: PartFrames, val sampleRate: Int)

    /**
     * Reads [part]; when the decoder began too close to the part's start or after it (an Ogg
     * seek can land a few hundred ms late), reads it again from further back.
     */
    private fun readPart(uri: Uri, part: SongPart, withPeaks: Boolean): PartRead {
        var read = readPartOnce(uri, part, withPeaks, PartDecoder.SETTLE_US)
        for (settleUs in RETRY_SETTLE_US) {
            if (read.frames.coversItsStart) break
            Log.i(TAG, "A part began late; reading it from ${settleUs / MICROS_PER_MS} ms before its start")
            read = readPartOnce(uri, part, withPeaks, settleUs)
        }
        return read
    }

    private fun readPartOnce(uri: Uri, part: SongPart, withPeaks: Boolean, settleUs: Long): PartRead {
        val peaks = PlacedPeaks(FRAMES_PER_BLOCK)
        var frames = PartFrames(null, null)
        var sampleRate = 0
        parts.decode(uri, part, withPeaks, settleUs) { timeUs, samples, count, channels, rate ->
            if (sampleRate == 0) {
                sampleRate = rate
                frames = PartFrames(
                    part.startUs.takeIf { it > 0 }?.let { frameAt(it, rate) },
                    part.endUs?.let { frameAt(it, rate) },
                    settleFrames = frameAt(MIN_SETTLE_US, rate),
                )
            } else if (rate != sampleRate) {
                throw AudioDecodeException("The sample rate changed")
            }
            val firstFrame = frameAt(timeUs, rate)
            if (withPeaks) peaks.add(firstFrame, samples, count, channels, fromFrame = frameAt(part.startUs, rate))
            frames.add(firstFrame, count)
        }
        return PartRead(peaks, frames, sampleRate)
    }

    private fun readWhole(uri: Uri, withPeaks: Boolean): ReadSong {
        val peaks = WaveformPeaks()
        var frames = 0L
        val sampleRate = decoder.decode(
            uri,
            onFormat = {},
            onMono = { _, count -> frames += count },
            onInterleaved = if (withPeaks) peaks::add else null,
        )
        if (sampleRate <= 0 || frames == 0L) throw AudioDecodeException("The song has no sound")
        return ReadSong(peaks::levels, peaks.framesPerBlock, frames, sampleRate, "one read")
    }

    private companion object {
        const val TAG = "DecoderTrimAudio"
        const val MS_PER_SECOND = 1000L
        const val MICROS_PER_SECOND = 1_000_000L
        const val MICROS_PER_MS = 1000L

        /** How long before its start a part's decoder must begin (an Opus decoder drops 80 ms after a seek). */
        const val MIN_SETTLE_US = 100_000L

        /** How far back a part that began late is read again from: 2 s, then 10 s. */
        val RETRY_SETTLE_US = listOf(2_000_000L, 10_000_000L)
        const val MP3_MIME = "audio/mpeg"

        /** As [WaveformPeaks]' blocks, so both ways give the same waveform. */
        const val FRAMES_PER_BLOCK = 1024

        /** Shorter songs read fast enough from start to end. */
        const val MIN_PARTED_US = 20_000_000L

        /** Decoders side by side until the trim page says how many (tuning.json `trimSong`). */
        const val DEFAULT_MAX_DECODERS = 4

        /** The song's frame at [timeUs], to the nearest frame. */
        fun frameAt(timeUs: Long, sampleRate: Int): Long =
            Math.floorDiv(timeUs * sampleRate + MICROS_PER_SECOND / 2, MICROS_PER_SECOND)
    }
}
