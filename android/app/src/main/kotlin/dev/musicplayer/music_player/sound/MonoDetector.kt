package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import java.nio.ByteBuffer
import kotlin.math.abs

/**
 * Finds out whether the playing song is mono: one channel, or two that are (nearly) the same. It
 * looks at one frame in [FRAME_STEP] of the decoded sound, so it costs next to nothing. Two channels
 * count as mono after [SECONDS_TO_BE_SURE] of sound without a difference, and as stereo again at the
 * first window with one.
 */
@OptIn(UnstableApi::class)
class MonoDetector {
    var isMono = false
        private set

    private var channelCount = 0
    private var windowFrames = 1
    private var framesSeen = 0
    private var middleSum = 0.0
    private var sideSum = 0.0
    private var sameWindows = 0

    fun startSong(sampleRateHz: Int, channelCount: Int) {
        this.channelCount = channelCount
        windowFrames = maxOf(1, (sampleRateHz * WINDOW_SECONDS / FRAME_STEP).toInt())
        isMono = channelCount == 1
        sameWindows = 0
        startWindow()
    }

    /** Looks at interleaved sound without taking it from [input]. True when [isMono] changed. */
    fun look(input: ByteBuffer, encoding: Int): Boolean {
        if (channelCount != 2) return false
        val isFloat = encoding == C.ENCODING_PCM_FLOAT
        val sampleBytes = if (isFloat) Float.SIZE_BYTES else Short.SIZE_BYTES
        val before = isMono
        var at = input.position()
        val end = input.limit() - 2 * sampleBytes
        while (at <= end) {
            val left = if (isFloat) input.getFloat(at).toDouble() else input.getShort(at) / PCM_16BIT_FULL_SCALE
            val right = if (isFloat) input.getFloat(at + sampleBytes).toDouble() else input.getShort(at + sampleBytes) / PCM_16BIT_FULL_SCALE
            middleSum += abs(left + right)
            sideSum += abs(left - right)
            if (++framesSeen == windowFrames) endWindow()
            at += FRAME_STEP * 2 * sampleBytes
        }
        return isMono != before
    }

    private fun endWindow() {
        val isAudible = middleSum + sideSum > windowFrames * SILENCE
        if (isAudible && sideSum > middleSum * SAME_SIDE_SHARE) {
            sameWindows = 0
            isMono = false
        } else if (isAudible && ++sameWindows * WINDOW_SECONDS >= SECONDS_TO_BE_SURE) {
            isMono = true
        }
        startWindow()
    }

    private fun startWindow() {
        framesSeen = 0
        middleSum = 0.0
        sideSum = 0.0
    }

    private companion object {
        const val FRAME_STEP = 16
        const val WINDOW_SECONDS = 0.25
        const val SECONDS_TO_BE_SURE = 3.0

        /** Below this share of the middle, the difference is only what MP3 coding leaves. */
        const val SAME_SIDE_SHARE = 0.01

        /** −60 dB: quieter windows say nothing. */
        const val SILENCE = 0.001
        const val PCM_16BIT_FULL_SCALE = 32768.0
    }
}
