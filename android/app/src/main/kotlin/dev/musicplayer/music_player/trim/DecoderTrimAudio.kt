package dev.musicplayer.music_player.trim

import android.net.Uri
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import java.io.File

/**
 * The trim page's decoding, on the analysis decoders ([AudioDecoder]: the in-app MP3 decoder,
 * MediaCodec for the rest): a song's waveform, and the decoded length of a cut copy.
 */
class DecoderTrimAudio(private val decoder: AudioDecoder) : DecodedLength {

    /** The song's waveform. Throws [AudioDecodeException]. */
    fun waveform(uri: Uri): Waveform {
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
        const val MS_PER_SECOND = 1000L
    }
}
