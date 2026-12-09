package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessorChain
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.SilenceSkippingAudioProcessor

/**
 * ExoPlayer's own audio steps (silence skipping, then Sonic for speed and pitch) followed by the
 * sound engine's [SoundAudioProcessor].
 *
 * The sound step must come last: Sonic takes only 16-bit sound, and the sound step sends float.
 * DefaultAudioSink's own "custom processors" slot can't be used, because it puts them before
 * Sonic. Speed, pitch and silence skipping are still handled by Media3's default chain; only
 * the pipeline sees Sonic through [EndOnceSonicAudioProcessor], so a drain always ends.
 */
@OptIn(UnstableApi::class)
class SoundAudioProcessorChain(private val soundProcessor: SoundAudioProcessor) : AudioProcessorChain {
    private val silenceSkipping = SilenceSkippingAudioProcessor()
    private val sonic = SonicAudioProcessor()
    private val defaultChain = DefaultAudioSink.DefaultAudioProcessorChain(emptyArray(), silenceSkipping, sonic)
    private val audioProcessors = arrayOf(silenceSkipping, EndOnceSonicAudioProcessor(sonic), soundProcessor)

    override fun getAudioProcessors(): Array<AudioProcessor> = audioProcessors.copyOf()

    override fun applyPlaybackParameters(playbackParameters: PlaybackParameters): PlaybackParameters =
        defaultChain.applyPlaybackParameters(playbackParameters).also { soundProcessor.setSpeed(it.speed) }

    override fun applySkipSilenceEnabled(skipSilenceEnabled: Boolean): Boolean =
        defaultChain.applySkipSilenceEnabled(skipSilenceEnabled)

    override fun getMediaDuration(playoutDuration: Long): Long = defaultChain.getMediaDuration(playoutDuration)

    override fun getSkippedOutputFrameCount(): Long = defaultChain.skippedOutputFrameCount
}
