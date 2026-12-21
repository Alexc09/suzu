package dev.musicplayer.music_player.trim

import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * A waveform collected from parts of a song decoded side by side: each decoded chunk is placed by
 * its time, so the parts may come in any order and may overlap (a block keeps its loudest sample,
 * whichever part gave it). The blocks are those of [WaveformPeaks]: block n holds frames
 * n × [framesPerBlock] up to the next block.
 */
class PlacedPeaks(val framesPerBlock: Int) {
    private var blockPeaks = FloatArray(INITIAL_BLOCKS)
    private var blockCount = 0

    /**
     * [frames] frames of [channels] interleaved samples, of which the first is the song's frame
     * [firstFrame]. Frames before [fromFrame] are left out (a part's first frames after a seek).
     */
    fun add(firstFrame: Long, samples: FloatArray, frames: Int, channels: Int, fromFrame: Long = 0) {
        val skip = (fromFrame - firstFrame).coerceIn(0, frames.toLong()).toInt()
        if (skip == frames) return
        ensureBlocks(blockOf(firstFrame + frames - 1) + 1)
        var block = blockOf(firstFrame + skip)
        var blockEnd = (block + 1L) * framesPerBlock
        var peak = blockPeaks[block]
        var index = skip * channels
        for (frame in skip until frames) {
            if (firstFrame + frame >= blockEnd) {
                blockPeaks[block] = peak
                block++
                blockEnd += framesPerBlock
                peak = blockPeaks[block]
            }
            for (c in 0 until channels) {
                val level = abs(samples[index++])
                if (level > peak) peak = level
            }
        }
        blockPeaks[block] = peak
    }

    /** Takes in [other]'s blocks (the same [framesPerBlock]). */
    fun merge(other: PlacedPeaks) {
        ensureBlocks(other.blockCount)
        for (block in 0 until other.blockCount) {
            if (other.blockPeaks[block] > blockPeaks[block]) blockPeaks[block] = other.blockPeaks[block]
        }
    }

    /** As [WaveformPeaks.levels]: 0–255, where 255 is the song's loudest block. */
    fun levels(): ByteArray {
        var loudest = 0f
        for (block in 0 until blockCount) if (blockPeaks[block] > loudest) loudest = blockPeaks[block]
        if (loudest == 0f) return ByteArray(blockCount)
        return ByteArray(blockCount) { (blockPeaks[it] / loudest * FULL_LEVEL).roundToInt().toByte() }
    }

    private fun blockOf(frame: Long): Int = (frame.coerceAtLeast(0) / framesPerBlock).toInt()

    private fun ensureBlocks(count: Int) {
        if (count > blockPeaks.size) blockPeaks = blockPeaks.copyOf(maxOf(count, blockPeaks.size * 2))
        if (count > blockCount) blockCount = count
    }

    companion object {
        /**
         * The [parts] equal parts of a song of [durationUs]; the last one runs to the song's end, as
         * a declared length can be short.
         */
        fun partsOf(durationUs: Long, parts: Int): List<SongPart> {
            val step = durationUs / parts
            return List(parts) { part ->
                val startUs = part * step
                SongPart(startUs, if (part == parts - 1) null else startUs + step)
            }
        }

        private const val FULL_LEVEL = 255
        private const val INITIAL_BLOCKS = 4096
    }
}

/** A part of a song from [startUs] up to [endUs] (null: to the end). */
data class SongPart(val startUs: Long, val endUs: Long?)
