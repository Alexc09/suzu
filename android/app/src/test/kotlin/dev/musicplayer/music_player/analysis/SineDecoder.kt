package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin

/**
 * Sends [seconds] of a 1 kHz sine at [levelDb] dBFS on every channel, in chunks, as the platform
 * decoder would. [levelDb] null sends silence. [declaresLength] false acts like a file that does
 * not declare its length. [extraFrames] are sent after the declared length, as AAC decoders send
 * their priming and padding frames beyond the length an m4a declares.
 */
class SineDecoder(
    context: Context,
    private val seconds: Int,
    private val channels: Int = 2,
    private val rate: Int = 44_100,
    private val levelDb: Double? = -23.0,
    private val declaresLength: Boolean = true,
    private val extraFrames: Int = 0,
) : AudioDecoder(context, mp3 = null) {
    var decodeCount = 0

    override fun decode(
        uri: Uri,
        onFormat: (DecodedFormat) -> Unit,
        onMono: (FloatArray, Int) -> Unit,
        onInterleaved: InterleavedChunk?,
    ): Int {
        decodeCount++
        val declared = seconds.toLong() * rate
        val total = declared + extraFrames
        onFormat(DecodedFormat(rate, if (declaresLength) declared else null))
        val frames = 4096
        val chunk = FloatArray(frames * channels)
        val mono = FloatArray(frames)
        val amplitude = levelDb?.let { 10.0.pow(it / 20.0) } ?: 0.0
        var n = 0L
        while (n < total) {
            val count = minOf(frames.toLong(), total - n).toInt()
            for (f in 0 until count) {
                val value = (amplitude * sin(2 * PI * 1000.0 * ((n + f) % rate) / rate)).toFloat()
                for (c in 0 until channels) chunk[f * channels + c] = value
                mono[f] = value
            }
            onInterleaved?.invoke(chunk, count, channels)
            onMono(mono, count)
            n += count
        }
        return rate
    }
}
