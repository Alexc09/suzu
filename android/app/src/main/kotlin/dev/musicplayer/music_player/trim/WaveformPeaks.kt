package dev.musicplayer.music_player.trim

import kotlin.math.abs

/**
 * Collects a song's waveform while it decodes, without holding the audio: the loudest sample of
 * every block of [framesPerBlock] frames (about 23 ms at 44.1 kHz), then [bins] groups those
 * blocks into the number of slices the page draws.
 */
class WaveformPeaks(private val framesPerBlock: Int = DEFAULT_FRAMES_PER_BLOCK) {
    private var blockPeaks = FloatArray(INITIAL_BLOCKS)
    private var blockCount = 0
    private var framesInBlock = 0
    private var peakInBlock = 0f

    /** One decoded chunk: [frames] frames of [channels] interleaved samples. */
    fun add(samples: FloatArray, frames: Int, channels: Int) {
        var index = 0
        repeat(frames) {
            for (c in 0 until channels) {
                val level = abs(samples[index++])
                if (level > peakInBlock) peakInBlock = level
            }
            if (++framesInBlock == framesPerBlock) closeBlock()
        }
    }

    /** The loudest sample (0–1) in each of [count] equal slices of the song; zeros when it was silent or empty. */
    fun bins(count: Int): DoubleArray {
        require(count > 0) { "At least one slice" }
        if (framesInBlock > 0) closeBlock()
        val result = DoubleArray(count)
        if (blockCount == 0) return result
        for (bin in 0 until count) {
            val from = (bin.toLong() * blockCount / count).toInt()
            val to = maxOf(from + 1, ((bin + 1).toLong() * blockCount / count).toInt()).coerceAtMost(blockCount)
            var peak = 0f
            for (block in from until to) if (blockPeaks[block] > peak) peak = blockPeaks[block]
            result[bin] = peak.toDouble().coerceIn(0.0, 1.0)
        }
        return result
    }

    private fun closeBlock() {
        if (blockCount == blockPeaks.size) blockPeaks = blockPeaks.copyOf(blockPeaks.size * 2)
        blockPeaks[blockCount++] = peakInBlock
        framesInBlock = 0
        peakInBlock = 0f
    }

    private companion object {
        const val DEFAULT_FRAMES_PER_BLOCK = 1024
        const val INITIAL_BLOCKS = 16_384
    }
}
