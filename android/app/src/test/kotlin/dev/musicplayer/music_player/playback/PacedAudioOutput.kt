package dev.musicplayer.music_player.playback

import android.content.Context
import android.media.AudioDeviceInfo
import android.os.SystemClock
import androidx.media3.common.C
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.util.Util
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.AudioTrackAudioOutputProvider
import androidx.media3.exoplayer.audio.ForwardingAudioOutputProvider
import androidx.media3.exoplayer.audio.ForwardingAudioSink
import java.nio.ByteBuffer
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * Audio outputs that play as fast as the test's clock runs, and keep what was heard. (Robolectric's
 * own output plays everything it is given at once, so a song would be over before the app could
 * react to it.)
 */
class PacedAudioOutputs(context: Context) : ForwardingAudioOutputProvider(AudioTrackAudioOutputProvider.Builder(context).build()) {
    /** The loudest sample of every [BLOCK_MS] that was sent, in order. */
    val heard = CopyOnWriteArrayList<Float>()

    /** The same for the sound that has left the speaker, at the volume it had there. */
    val played = CopyOnWriteArrayList<Float>()

    /** How much sound the output takes ahead. */
    var bufferUs = BUFFER_US

    /** How many outputs were opened. */
    val opened = AtomicInteger()

    override fun getAudioOutput(config: AudioOutputProvider.OutputConfig): AudioOutput {
        opened.incrementAndGet()
        return PacedOutput(config)
    }

    private inner class PacedOutput(private val config: AudioOutputProvider.OutputConfig) : AudioOutput {
        private val channels = Integer.bitCount(config.channelMask)
        private val bytesPerFrame = channels * if (config.encoding == C.ENCODING_PCM_FLOAT) 4 else 2
        private val framesPerBlock = config.sampleRate * BLOCK_MS / 1000
        private var writtenFrames = 0L
        private var playedUs = 0L
        private var playingSinceMs: Long? = null
        private var blockFrames = 0
        private var blockPeak = 0f
        private var volume = 1f

        /** The blocks still to be played, with the time each ends at. */
        private val waiting = ArrayDeque<Pair<Long, Float>>()

        init {
            check(config.encoding == C.ENCODING_PCM_FLOAT || config.encoding == C.ENCODING_PCM_16BIT)
        }

        private val writtenUs get() = writtenFrames * C.MICROS_PER_SECOND / config.sampleRate

        override fun play() {
            if (playingSinceMs == null) playingSinceMs = SystemClock.elapsedRealtime()
        }

        override fun pause() {
            playedUs = positionUs
            playingSinceMs = null
        }

        override fun getPositionUs(): Long {
            val since = playingSinceMs ?: return playedUs
            val now = SystemClock.elapsedRealtime()
            playedUs = min(writtenUs, playedUs + (now - since) * 1000)
            playingSinceMs = now
            while (waiting.isNotEmpty() && waiting.first().first <= playedUs) played += waiting.removeFirst().second * volume
            return playedUs
        }

        override fun write(buffer: ByteBuffer, accessUnits: Int, presentationTimeUs: Long): Boolean {
            val room = max(0L, bufferUs - (writtenUs - positionUs)) * config.sampleRate / C.MICROS_PER_SECOND
            repeat(min(room, (buffer.remaining() / bytesPerFrame).toLong()).toInt()) {
                repeat(channels) {
                    val sample = if (config.encoding == C.ENCODING_PCM_FLOAT) buffer.float else buffer.short / 32768f
                    blockPeak = max(blockPeak, abs(sample))
                }
                writtenFrames++
                if (++blockFrames == framesPerBlock) {
                    heard += blockPeak
                    waiting += writtenUs to blockPeak
                    blockFrames = 0
                    blockPeak = 0f
                }
            }
            return !buffer.hasRemaining()
        }

        override fun flush() {
            writtenFrames = 0
            playedUs = 0
            waiting.clear()
            if (playingSinceMs != null) playingSinceMs = SystemClock.elapsedRealtime()
        }

        override fun stop() = Unit
        override fun release() = Unit

        override fun setVolume(volume: Float) {
            positionUs // What has played until now had the volume from before.
            this.volume = volume
        }

        override fun isOffloadedPlayback() = false
        override fun getAudioSessionId() = 1
        override fun getSampleRate() = config.sampleRate
        override fun getBufferSizeInFrames() = bufferUs * config.sampleRate / C.MICROS_PER_SECOND
        override fun getPlaybackParameters(): PlaybackParameters = PlaybackParameters.DEFAULT
        override fun isStalled() = false
        override fun addListener(listener: AudioOutput.Listener) = Unit
        override fun removeListener(listener: AudioOutput.Listener) = Unit
        override fun setPlaybackParameters(playbackParameters: PlaybackParameters) = Unit
        override fun setOffloadDelayPadding(delayInFrames: Int, paddingInFrames: Int) = Unit
        override fun setOffloadEndOfStream() = Unit
        override fun attachAuxEffect(effectId: Int) = Unit
        override fun setAuxEffectSendLevel(level: Float) = Unit
        override fun setPreferredDevice(preferredDevice: AudioDeviceInfo?) = Unit
    }

    companion object {
        const val BLOCK_MS = 10
        private const val BUFFER_US = 250_000L
    }
}

/**
 * Takes sound no faster than a phone's decoder gives it: [speed] times as fast as it plays (null: at
 * once). The tests' own decoding takes no time, so a long silence would be skipped in one go.
 */
class PacedDecodingSink(sink: AudioSink, private val speed: () -> Double?) : ForwardingAudioSink(sink) {
    private var bytesPerMs = 0.0
    private var decodedAtMs = 0.0
    private var current: ByteBuffer? = null

    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        val format = audioSinkConfig.format
        bytesPerMs = Util.getPcmFrameSize(format.pcmEncoding, format.channelCount) * format.sampleRate / 1000.0
        super.configure(audioSinkConfig)
    }

    override fun handleBuffer(buffer: ByteBuffer, presentationTimeUs: Long, encodedAccessUnitCount: Int): Boolean {
        val speed = speed()
        if (speed != null && buffer !== current) {
            val nowMs = SystemClock.elapsedRealtime().toDouble()
            if (nowMs < decodedAtMs) return false
            // The player asks every 10 ms: what was ready in between counts.
            decodedAtMs = max(decodedAtMs, nowMs - 10) + buffer.remaining() / bytesPerMs / speed
            current = buffer
        }
        return super.handleBuffer(buffer, presentationTimeUs, encodedAccessUnitCount).also { isTaken -> if (isTaken) current = null }
    }

    override fun flush() {
        current = null
        super.flush()
    }
}
