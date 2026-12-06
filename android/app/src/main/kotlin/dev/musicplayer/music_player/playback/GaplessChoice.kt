package dev.musicplayer.music_player.playback

import androidx.annotation.OptIn
import androidx.media3.common.Format
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink

/**
 * Settings › Playback › "Gapless playback" (on by default). MP3 and AAC files start and end with
 * a little silence the encoder adds (the encoder delay and padding, written in the file's
 * gapless info). Media3 cuts it, so an album that flows on plays without a break: that is "on".
 * With the switch off, this sink tells Media3 the file has none, so the silence is kept and a
 * short gap is heard between songs, as in players without gapless playback. Applies from the
 * next song the player prepares.
 */
@OptIn(UnstableApi::class)
class GaplessChoiceAudioSink(sink: AudioSink, private val isGapless: () -> Boolean) : ForwardingAudioSink(sink) {
    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        super.configure(if (isGapless()) audioSinkConfig else withoutGaplessInfo(audioSinkConfig))
    }

    companion object {
        fun withoutGaplessInfo(config: AudioSink.AudioSinkConfig): AudioSink.AudioSinkConfig {
            if (config.format.encoderDelay == 0 && config.format.encoderPadding == 0) return config
            return AudioSink.AudioSinkConfig.Builder(withoutGaplessInfo(config.format))
                .setPreferredBufferSizeOverride(config.preferredBufferSizeOverride)
                .setOutputChannelMapping(config.outputChannelMapping)
                .setTimeline(config.timeline)
                .setMediaPeriodId(config.mediaPeriodId)
                .build()
        }

        fun withoutGaplessInfo(format: Format): Format =
            format.buildUpon().setEncoderDelay(0).setEncoderPadding(0).build()
    }
}
