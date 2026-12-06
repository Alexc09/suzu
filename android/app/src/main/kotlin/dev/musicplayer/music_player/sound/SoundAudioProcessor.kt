package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.AudioProcessor.StreamMetadata
import androidx.media3.common.audio.AudioProcessor.UnhandledAudioFormatException
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import java.nio.ByteBuffer
import java.util.Locale
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.pow
import kotlin.math.roundToInt

/** The song a stream plays and how loud it is. */
data class StreamSong(val songId: Long, val loudness: SongLoudness)

/**
 * The sound engine's audio step, last in ExoPlayer's chain (after speed and pitch). Each frame:
 * preamp and levelling gain → equalizer filters → peak limiter. Takes 16-bit or float PCM with any
 * rate and channel count and always sends float, so boosts keep their detail until the limiter.
 *
 * It is always active, even with nothing to do (a bypass would need a reconfigure, which is a
 * gap in the music). New settings ([setSpec]) may come from any thread; the audio thread picks
 * them up at the next buffer and changes without a click: gains glide over [GAIN_RAMP_SECONDS] and
 * a new curve crossfades from the old one over [CURVE_CROSSFADE_SECONDS].
 *
 * [streamSongOf] says which song a new stream plays (see [SongLoudnessTracker]); [log] gets one
 * line per song.
 */
@OptIn(UnstableApi::class)
class SoundAudioProcessor(
    initialSpec: SoundChainSpec,
    private val streamSongOf: (StreamMetadata) -> StreamSong? = { null },
    private val log: (String) -> Unit = {},
) : BaseAudioProcessor() {
    @Volatile
    private var pendingSpec: SoundChainSpec = initialSpec
    private val playingSong = AtomicReference<StreamSong?>(null)

    // Everything below is used by the audio thread only.
    private var appliedSpec: SoundChainSpec? = null
    private var appliedSong: StreamSong? = null
    private var sampleRateHz = 0
    private var channelCount = 0
    private var isFloatInput = false
    private var cascade = FilterCascade(emptyList(), 0)
    private var fadingFromCascade: FilterCascade? = null
    private var fadeFrames = 0
    private var fadeFramesDone = 0
    private var gain = GainRamp(0)
    private var limiter: PeakLimiter? = null
    private var frame = DoubleArray(0)
    private var limitedFrame = DoubleArray(0)

    /** The stream ended and the limiter's last frames still have to go out. */
    private var isTailPending = false

    /** Plays with [spec] from the next buffer on. Any thread. */
    fun setSpec(spec: SoundChainSpec) {
        pendingSpec = spec
    }

    /**
     * The playback service's own view of which song plays (a backup for streams whose start
     * didn't name the song). Ignored while the stream start has named a different song, which is
     * then the newer one: the stream start runs ahead of what is heard.
     */
    fun onSongPlaying(song: StreamSong) {
        playingSong.updateAndGet { current -> if (current == null || current.songId == song.songId) song else current }
    }

    override fun onConfigure(inputAudioFormat: AudioFormat): AudioFormat {
        val encoding = inputAudioFormat.encoding
        if (encoding != C.ENCODING_PCM_16BIT && encoding != C.ENCODING_PCM_FLOAT) {
            throw UnhandledAudioFormatException(inputAudioFormat)
        }
        return AudioFormat(inputAudioFormat.sampleRate, inputAudioFormat.channelCount, C.ENCODING_PCM_FLOAT)
    }

    override fun onFlush(streamMetadata: StreamMetadata) {
        isTailPending = false
        // Media3 may flush before the first configure; there is nothing to prepare yet.
        if (inputAudioFormat == AudioFormat.NOT_SET) return
        prepareFor(inputAudioFormat)
        streamSongOf(streamMetadata)?.let { playingSong.set(it) }
        // A flush is a fresh start (seek or new song): no old sound to glide from.
        applyPendingChanges()
        gain.jumpTo(targetGain())
    }

    override fun onReset() {
        isTailPending = false
        sampleRateHz = 0
        channelCount = 0
        appliedSpec = null
        appliedSong = null
        fadingFromCascade = null
        limiter = null
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        val limiter = checkNotNull(limiter) { "Audio arrived before the first flush" }
        if (isTailPending) {
            // After the end of the stream the pipeline only asks for what is left.
            writeTail(limiter)
            return
        }
        applyPendingChanges()
        val frameCount = inputBuffer.remaining() / inputAudioFormat.bytesPerFrame
        if (frameCount == 0) return
        val output = replaceOutputBuffer(frameCount * channelCount * Float.SIZE_BYTES)
        repeat(frameCount) {
            for (channel in 0 until channelCount) frame[channel] = readSample(inputBuffer)
            processFrame()
            if (limiter.process(frame, limitedFrame)) writeFrame(output)
        }
        output.flip()
    }

    /**
     * Marks the limiter's last frames to go out at the next [queueInput]. Not written here: Media3's
     * AudioProcessingPipeline calls this again on every pass while the step before this one has
     * ended (an AAC or MP3 file's trimming, Sonic at a speed other than 1×), and its output slot
     * may still hold this step's last buffer unread. Writing the tail here each time overwrote
     * that buffer and sent 2 ms more of silence on every call, so the stream never ended: the
     * clock ran past the song's end in silence and the queue never moved on (R1-A01).
     */
    override fun onQueueEndOfStream() {
        val limiter = limiter ?: return
        if (limiter.pendingFrameCount > 0) isTailPending = true
    }

    override fun isEnded(): Boolean = !isTailPending && super.isEnded()

    /** Lets the last frames out of the limiter's delay line, once. */
    private fun writeTail(limiter: PeakLimiter) {
        isTailPending = false
        val pendingFrames = limiter.pendingFrameCount
        if (pendingFrames == 0) return
        val output = replaceOutputBuffer(pendingFrames * channelCount * Float.SIZE_BYTES)
        frame.fill(0.0)
        repeat(limiter.delayFrames) {
            if (limiter.process(frame, limitedFrame)) writeFrame(output)
        }
        output.flip()
        // Emptied: a repeated end-of-stream call finds nothing left to send.
        limiter.reset()
    }

    private fun readSample(input: ByteBuffer): Double =
        if (isFloatInput) input.float.toDouble() else input.short / PCM_16BIT_FULL_SCALE

    private fun writeFrame(output: ByteBuffer) {
        for (channel in 0 until channelCount) output.putFloat(limitedFrame[channel].toFloat())
    }

    private fun processFrame() {
        val frameGain = gain.next()
        for (channel in 0 until channelCount) frame[channel] *= frameGain
        val fadingFrom = fadingFromCascade
        if (fadingFrom == null) {
            cascade.processFrame(frame)
            return
        }
        fadeFramesDone++
        val newWeight = fadeFramesDone.toDouble() / fadeFrames
        for (channel in 0 until channelCount) {
            val oldSample = fadingFrom.process(frame[channel], channel)
            val newSample = cascade.process(frame[channel], channel)
            frame[channel] = oldSample + (newSample - oldSample) * newWeight
        }
        if (fadeFramesDone >= fadeFrames) fadingFromCascade = null
    }

    /** New format: design everything for its rate and channels. Same format: empty the memory. */
    private fun prepareFor(format: AudioFormat) {
        isFloatInput = format.encoding == C.ENCODING_PCM_FLOAT
        if (format.sampleRate == sampleRateHz && format.channelCount == channelCount) {
            fadingFromCascade = null
            cascade.reset()
            limiter?.reset()
            return
        }
        sampleRateHz = format.sampleRate
        channelCount = format.channelCount
        frame = DoubleArray(channelCount)
        limitedFrame = DoubleArray(channelCount)
        limiter = PeakLimiter(sampleRateHz, channelCount)
        gain = GainRamp(framesIn(GAIN_RAMP_SECONDS))
        fadeFrames = framesIn(CURVE_CROSSFADE_SECONDS)
        fadingFromCascade = null
        appliedSpec = null
    }

    /** Picks up new settings and a new song, between buffers. */
    private fun applyPendingChanges() {
        val spec = pendingSpec
        val isFading = fadingFromCascade != null
        // A change that comes mid-fade waits for the fade to end (at most one crossfade long).
        if (spec !== appliedSpec && !isFading) applySpec(spec)
        val song = playingSong.get()
        if (song != appliedSong) {
            appliedSong = song
            song?.let(::logSong)
        }
        gain.glideTo(targetGain())
    }

    private fun applySpec(spec: SoundChainSpec) {
        val previous = appliedSpec
        appliedSpec = spec
        if (previous != null && previous.filters == spec.filters) return
        val newCascade = FilterCascade(
            spec.filters.map { BiquadDesign.design(it.type, it.frequencyHz, it.gainDb, it.q, sampleRateHz.toDouble()) },
            channelCount,
        )
        if (previous != null) {
            newCascade.copyStateFrom(cascade)
            fadingFromCascade = cascade
            fadeFramesDone = 0
        }
        cascade = newCascade
    }

    private fun targetGain(): Double {
        val spec = appliedSpec ?: return 1.0
        val loudness = appliedSong?.loudness ?: SongLevelling.loudnessOf(null, null)
        val gainDb = spec.preampDb + SongLevelling.gainDb(spec.isLevellingOn, spec.targetLufs, loudness)
        return decibelsToGain(gainDb)
    }

    private fun logSong(song: StreamSong) {
        val spec = appliedSpec ?: pendingSpec
        val levellingDb = SongLevelling.gainDb(spec.isLevellingOn, spec.targetLufs, song.loudness)
        val levelling = if (spec.isLevellingOn) "on" else "off"
        log(
            String.format(
                Locale.ROOT,
                "song %d: loudness %.1f LUFS (%s), levelling %s, gain %.1f dB",
                song.songId,
                song.loudness.lufs,
                song.loudness.source.logName,
                levelling,
                levellingDb,
            ),
        )
    }

    private fun framesIn(seconds: Double): Int = maxOf(1, (seconds * sampleRateHz).roundToInt())

    companion object {
        /** Preamp and levelling changes glide over this long. */
        const val GAIN_RAMP_SECONDS = 0.03

        /** A new equalizer curve fades in over this long. */
        const val CURVE_CROSSFADE_SECONDS = 0.02

        /** 16-bit samples run from −32768 to 32767. */
        private const val PCM_16BIT_FULL_SCALE = 32768.0

        /** Amplitude gain = 10^(dB / 20). */
        private const val DB_PER_AMPLITUDE_DECADE = 20.0

        fun decibelsToGain(gainDb: Double): Double = 10.0.pow(gainDb / DB_PER_AMPLITUDE_DECADE)
    }
}
