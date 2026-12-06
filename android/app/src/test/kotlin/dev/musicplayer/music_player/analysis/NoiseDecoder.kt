package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import java.util.Random

/**
 * Sends [seconds] of mono noise whose loudness changes every second, in chunks of varying size,
 * as the platform decoder would. [declaresLength] false acts like a file that does not declare it.
 */
class NoiseDecoder(
    context: Context,
    private val seconds: Double,
    private val rate: Int = 22_050,
    private val declaresLength: Boolean = true,
    private val seed: Long = 5,
) : AudioDecoder(context) {
    /** The mono samples it sends. */
    fun samples(): FloatArray {
        val random = Random(seed)
        val total = (seconds * rate).toInt()
        var level = 0.5f
        return FloatArray(total) { i ->
            if (i % rate == 0) level = 0.05f + random.nextFloat() * 0.9f
            (random.nextFloat() * 2 - 1) * level
        }
    }

    override fun decode(
        uri: Uri,
        onFormat: (DecodedFormat) -> Unit,
        onMono: (FloatArray, Int) -> Unit,
        onInterleaved: InterleavedChunk?,
    ): Int {
        val samples = samples()
        onFormat(DecodedFormat(rate, if (declaresLength) samples.size.toLong() else null))
        val sizes = Random(seed + 1)
        val chunk = FloatArray(8192)
        var n = 0
        while (n < samples.size) {
            val count = minOf(1 + sizes.nextInt(chunk.size), samples.size - n)
            System.arraycopy(samples, n, chunk, 0, count)
            onInterleaved?.invoke(chunk, count, 1)
            onMono(chunk, count)
            n += count
        }
        return rate
    }
}
