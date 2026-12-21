package dev.musicplayer.music_player.trim

import kotlin.math.abs
import kotlin.math.roundToInt

/** A song's waveform: one level (0–255) per block of [blockMs], and how long the song decodes to. */
class Waveform(val levels: ByteArray, val blockMs: Double, val durationMs: Long)

/**
 * Collects a song's waveform while it decodes, without holding the audio: the loudest sample of
 * every block of [framesPerBlock] frames (about 23 ms at 44.1 kHz). An hour is about 155,000
 * blocks.
 */
class WaveformPeaks(val framesPerBlock: Int = DEFAULT_FRAMES_PER_BLOCK) {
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

    /** Every block's loudest sample as a byte (0–255), scaled so the song's loudest one is 255. */
    fun levels(): ByteArray {
        if (framesInBlock > 0) closeBlock()
        var loudest = 0f
        for (block in 0 until blockCount) if (blockPeaks[block] > loudest) loudest = blockPeaks[block]
        if (loudest == 0f) return ByteArray(blockCount)
        return ByteArray(blockCount) { (blockPeaks[it] / loudest * FULL_LEVEL).roundToInt().toByte() }
    }

    private fun closeBlock() {
        if (blockCount == blockPeaks.size) blockPeaks = blockPeaks.copyOf(blockPeaks.size * 2)
        blockPeaks[blockCount++] = peakInBlock
        framesInBlock = 0
        peakInBlock = 0f
    }

    private companion object {
        const val DEFAULT_FRAMES_PER_BLOCK = 1024
        const val FULL_LEVEL = 255
        const val INITIAL_BLOCKS = 16_384
    }
}
