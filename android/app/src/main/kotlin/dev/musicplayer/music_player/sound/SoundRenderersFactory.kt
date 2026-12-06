package dev.musicplayer.music_player.sound

import android.content.Context
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink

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
        return TagReadingAudioSink(wrapSink(sink), tracker)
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
