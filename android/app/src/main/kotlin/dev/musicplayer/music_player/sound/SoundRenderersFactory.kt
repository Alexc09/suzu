package dev.musicplayer.music_player.sound

import android.content.Context
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink
import java.nio.ByteBuffer

/**
 * ExoPlayer's renderers with the sound engine in the audio sink: [SoundAudioProcessorChain] puts
 * [soundProcessor] after speed and pitch, and the sink tells [tracker] each stream's tags.
 * Float output stays off (Media3's default), so the steps before the sound step get 16-bit sound,
 * which Sonic (speed and pitch) needs. The sound step turns it into float itself.
 */
@OptIn(UnstableApi::class)
class SoundRenderersFactory(
    context: Context,
    private val soundProcessor: SoundAudioProcessor,
    private val tracker: SongLoudnessTracker,
    /** Wraps the audio sink (Settings › Playback › Gapless playback); none by default. */
    private val wrapSink: (AudioSink) -> AudioSink = { it },
) : DefaultRenderersFactory(context) {
    override fun buildAudioSink(
        context: Context,
        enableFloatOutput: Boolean,
        enableAudioOutputPlaybackParams: Boolean,
    ): AudioSink {
        val sink = DefaultAudioSink.Builder(context)
            .setEnableFloatOutput(enableFloatOutput)
            .setEnableAudioOutputPlaybackParameters(enableAudioOutputPlaybackParams)
            .setAudioProcessorChain(SoundAudioProcessorChain(soundProcessor))
            .build()
        val stereoSwitching = StereoSwitchingAudioSink(sink, soundProcessor)
        return TagReadingAudioSink(wrapSink(DropReportingAudioSink(stereoSwitching, soundProcessor)), tracker)
    }
}

/**
 * Passes every call on, and tells the sound step when the player throws sound away. The sink's own
 * flushes between two songs or speeds don't come through here: there the music goes on.
 */
@OptIn(UnstableApi::class)
private class DropReportingAudioSink(sink: AudioSink, private val soundProcessor: SoundAudioProcessor) :
    ForwardingAudioSink(sink) {
    override fun flush() {
        soundProcessor.onSoundDropped()
        super.flush()
    }
}

/**
 * Passes every call on, and configures the sink again with its last settings when the sound step
 * asks for it ([SoundAudioProcessor.takeStereoSwitch]: 8D switched on during a one-channel file).
 * The sink then plays out what it holds and opens a new output with two channels: a short break
 * in the music, only at that switch.
 */
@OptIn(UnstableApi::class)
internal class StereoSwitchingAudioSink(sink: AudioSink, private val soundProcessor: SoundAudioProcessor) :
    ForwardingAudioSink(sink) {
    private var lastConfig: AudioSink.AudioSinkConfig? = null

    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        lastConfig = audioSinkConfig
        super.configure(audioSinkConfig)
    }

    override fun handleBuffer(buffer: ByteBuffer, presentationTimeUs: Long, encodedAccessUnitCount: Int): Boolean {
        val config = lastConfig
        if (config != null && soundProcessor.takeStereoSwitch()) {
            try {
                super.configure(config)
            } catch (e: AudioSink.ConfigurationException) {
                Log.w(TAG, "Could not switch a one-channel song to two channels", e)
            }
        }
        return super.handleBuffer(buffer, presentationTimeUs, encodedAccessUnitCount)
    }

    override fun reset() {
        lastConfig = null
        super.reset()
    }

    private companion object {
        const val TAG = "StereoSwitchingSink"
    }
}

/** Passes every call on, and hands each stream's tags and period id to the tracker. */
@OptIn(UnstableApi::class)
private class TagReadingAudioSink(sink: AudioSink, private val tracker: SongLoudnessTracker) :
    ForwardingAudioSink(sink) {
    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        tracker.onStreamConfigured(audioSinkConfig.mediaPeriodId?.periodUid, audioSinkConfig.format.metadata)
        super.configure(audioSinkConfig)
    }
}
