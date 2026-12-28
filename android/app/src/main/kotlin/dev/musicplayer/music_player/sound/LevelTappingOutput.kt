package dev.musicplayer.music_player.sound

import android.content.Context
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioCapabilities
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.AudioTrackAudioOutputProvider
import androidx.media3.exoplayer.audio.ForwardingAudioOutput
import androidx.media3.exoplayer.audio.ForwardingAudioOutputProvider
import androidx.media3.exoplayer.audio.ForwardingAudioSink
import java.nio.ByteBuffer

/** Media3's own outputs, each with [tap] on what is written to it. */
@OptIn(UnstableApi::class)
class LevelTappingOutputProvider(
    private val audioTracks: AudioOutputProvider,
    private val tap: SoundLevelTap,
) : ForwardingAudioOutputProvider(audioTracks) {
    constructor(context: Context, tap: SoundLevelTap) : this(AudioTrackAudioOutputProvider.Builder(context).build(), tap)

    /** The sink knows them only from Media3's own provider: [AudioCapabilitiesSink] asks here instead. */
    val audioCapabilities: AudioCapabilities? get() = (audioTracks as? AudioTrackAudioOutputProvider)?.audioCapabilities

    override fun getAudioOutput(config: AudioOutputProvider.OutputConfig): AudioOutput {
        val output = super.getAudioOutput(config)
        // The sound step always sends float; anything else is not from it.
        if (config.encoding != C.ENCODING_PCM_FLOAT) return output
        return LevelTappingOutput(output, tap) { tap.open(config.sampleRate, Integer.bitCount(config.channelMask)) }
    }
}

/** Passes every call on. Only the playback thread calls it, like the output itself. */
@OptIn(UnstableApi::class)
private class LevelTappingOutput(output: AudioOutput, private val tap: SoundLevelTap, private val open: () -> PlayedSound) :
    ForwardingAudioOutput(output) {
    private var sound = open()

    override fun write(buffer: ByteBuffer, encodedAccessUnitCount: Int, presentationTimeUs: Long): Boolean {
        val from = buffer.position()
        // It may take only a part, and gets the rest again.
        val isAllTaken = super.write(buffer, encodedAccessUnitCount, presentationTimeUs)
        sound.onWrite(buffer, from, buffer.position())
        return isAllTaken
    }

    override fun getPositionUs(): Long = super.getPositionUs().also(sound::onPosition)

    override fun play() {
        sound.onPlay()
        super.play()
    }

    override fun pause() {
        sound.onPause()
        super.pause()
    }

    override fun flush() {
        super.flush()
        // Its positions begin again at 0.
        val volume = sound.volume
        tap.close(sound)
        sound = open().also { it.volume = volume }
    }

    override fun setVolume(volume: Float) {
        sound.volume = volume
        super.setVolume(volume)
    }

    override fun release() {
        tap.close(sound)
        super.release()
    }
}

/** Passes every call on, with the capabilities that the sink does not find behind [outputs]. */
@OptIn(UnstableApi::class)
class AudioCapabilitiesSink(sink: AudioSink, private val outputs: LevelTappingOutputProvider) : ForwardingAudioSink(sink) {
    override fun getAudioCapabilities(): AudioCapabilities? = outputs.audioCapabilities
}
