package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.util.UnstableApi
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.log10
import kotlin.math.sin
import kotlin.math.sqrt

/** Runs interleaved samples through a [SoundAudioProcessor] the way Media3's pipeline does. */
@OptIn(UnstableApi::class)
class ProcessorHarness(
    val processor: SoundAudioProcessor,
    val sampleRateHz: Int = 44_100,
    val channelCount: Int = 2,
    private val encoding: Int = C.ENCODING_PCM_FLOAT,
    /** False for speed tests: output is taken and dropped. */
    private val keepsOutput: Boolean = true,
) {
    private val output = ArrayList<Float>()

    init {
        processor.configure(AudioFormat(sampleRateHz, channelCount, encoding))
        processor.flush()
    }

    /** Feeds float samples (in blocks, like a decoder) and collects what comes out. */
    fun feed(samples: FloatArray, framesPerBlock: Int = 1024) {
        val samplesPerBlock = framesPerBlock * channelCount
        var start = 0
        while (start < samples.size) {
            val end = minOf(samples.size, start + samplesPerBlock)
            val bytesPerSample = if (encoding == C.ENCODING_PCM_16BIT) 2 else 4
            val buffer = ByteBuffer.allocateDirect((end - start) * bytesPerSample).order(ByteOrder.nativeOrder())
            for (i in start until end) {
                if (encoding == C.ENCODING_PCM_16BIT) buffer.putShort(samples[i].toInt().toShort()) else buffer.putFloat(samples[i])
            }
            buffer.flip()
            processor.queueInput(buffer)
            check(!buffer.hasRemaining()) { "The processor must take the whole buffer" }
            collect()
            start = end
        }
    }

    /** Ends the stream, lets the limiter's last frames out and returns everything that came out. */
    fun finish(): FloatArray {
        processor.queueEndOfStream()
        // Like Media3's pipeline: after the end, an empty input asks for what is left.
        processor.queueInput(EMPTY)
        collect()
        check(processor.isEnded)
        return output.toFloatArray()
    }

    private fun collect() {
        val buffer = processor.output
        if (!keepsOutput) buffer.position(buffer.limit())
        while (buffer.hasRemaining()) output.add(buffer.float)
    }

    companion object {
        private val EMPTY: ByteBuffer = ByteBuffer.allocateDirect(0).order(ByteOrder.nativeOrder())

        /** An interleaved sine on every channel. */
        fun sine(frequencyHz: Double, amplitude: Double, seconds: Double, sampleRateHz: Int = 44_100, channelCount: Int = 2): FloatArray {
            val frames = (seconds * sampleRateHz).toInt()
            return FloatArray(frames * channelCount) { i ->
                (amplitude * sin(2 * PI * frequencyHz * (i / channelCount) / sampleRateHz)).toFloat()
            }
        }

        /** RMS level in dB of channel 0 over frames [fromFrame, toFrame). */
        fun rmsDb(samples: FloatArray, fromFrame: Int, toFrame: Int, channelCount: Int = 2): Double {
            var sum = 0.0
            for (frame in fromFrame until toFrame) {
                val sample = samples[frame * channelCount].toDouble()
                sum += sample * sample
            }
            return 20 * log10(sqrt(sum / (toFrame - fromFrame)))
        }
    }
}
