package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessorChain
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi

/**
 * Silence skipping, then Sonic for speed and pitch, then the sound engine's [SoundAudioProcessor].
 * The steps get 16-bit sound, or float for a hi-res song ([HiResAudioSink][androidx.media3.exoplayer.audio.HiResAudioSink]).
 *
 * The sound step must come last: it sends float, and Media3's own speed and silence steps work on
 * what the file gave. DefaultAudioSink's "custom processors" slot can't be used, because it puts
 * them before Sonic. Silence skipping is [FloatSilenceSkippingAudioProcessor] (Media3's takes only
 * 16-bit) with the values of [SkippedSilence]; the calls below are those of Media3's DefaultAudioProcessorChain. Only the pipeline sees
 * Sonic through [EndOnceSonicAudioProcessor], so a drain always ends.
 */
@OptIn(UnstableApi::class)
class SoundAudioProcessorChain(private val soundProcessor: SoundAudioProcessor) : AudioProcessorChain {
    private val silenceSkipping = SkippedSilence.newProcessor()
    private val sonic = SonicAudioProcessor()
    private val audioProcessors = arrayOf(silenceSkipping, EndOnceSonicAudioProcessor(sonic), soundProcessor)

    override fun getAudioProcessors(): Array<AudioProcessor> = audioProcessors.copyOf()

    override fun applyPlaybackParameters(playbackParameters: PlaybackParameters): PlaybackParameters {
        sonic.setSpeed(playbackParameters.speed)
        sonic.setPitch(playbackParameters.pitch)
        soundProcessor.setSpeed(playbackParameters.speed)
        return playbackParameters
    }

    override fun applySkipSilenceEnabled(skipSilenceEnabled: Boolean): Boolean {
        silenceSkipping.setEnabled(skipSilenceEnabled)
        return skipSilenceEnabled
    }

    override fun getMediaDuration(playoutDuration: Long): Long =
        if (sonic.isActive) sonic.getMediaDuration(playoutDuration) else playoutDuration

    override fun getSkippedOutputFrameCount(): Long = silenceSkipping.skippedFrames
}
