package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.AudioProcessor.StreamMetadata
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi
import java.nio.ByteBuffer

/**
 * Media3's [SonicAudioProcessor] (speed and pitch), told of the end of each stream only once.
 *
 * Media3's AudioProcessingPipeline calls queueEndOfStream() on a step again on every pass while
 * the step before it has ended (an MP3's or AAC's trimming, silence skipping). Sonic pads its input
 * with silence on each call, and at a pitch below 1 it can give one more frame every time, so the
 * pipeline never ends and DefaultAudioSink's drain before a new speed spins the playback thread
 * (androidx/media#3623, still open in 1.11.1 and 1.12.0-rc01). The first call gives the same sound
 * as before; later calls only added those stray frames.
 */
@OptIn(UnstableApi::class)
class EndOnceSonicAudioProcessor(private val sonic: SonicAudioProcessor) : AudioProcessor {
    private var isEndQueued = false

    override fun queueEndOfStream() {
        if (isEndQueued) return
        isEndQueued = true
        sonic.queueEndOfStream()
    }

    override fun flush(streamMetadata: StreamMetadata) {
        isEndQueued = false
        sonic.flush(streamMetadata)
    }

    @Deprecated("Media3 calls flush(StreamMetadata)")
    override fun flush() = flush(StreamMetadata.DEFAULT)

    override fun reset() {
        isEndQueued = false
        sonic.reset()
    }

    override fun configure(inputAudioFormat: AudioFormat): AudioFormat = sonic.configure(inputAudioFormat)

    override fun isActive(): Boolean = sonic.isActive

    override fun queueInput(inputBuffer: ByteBuffer) = sonic.queueInput(inputBuffer)

    override fun getOutput(): ByteBuffer = sonic.output

    override fun isEnded(): Boolean = sonic.isEnded

    override fun getDurationAfterProcessorApplied(durationUs: Long): Long =
        sonic.getDurationAfterProcessorApplied(durationUs)
}
