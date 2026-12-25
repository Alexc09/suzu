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
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.pow
import kotlin.math.roundToInt

/** The song a stream plays, how loud it is and its tempo (null when not known). */
data class StreamSong(val songId: Long, val loudness: SongLoudness, val bpm: Double? = null)

/**
 * The sound engine's audio step, last in ExoPlayer's chain (after speed and pitch). Each frame:
 * preamp and levelling gain, loud parts softened ([LoudPartSoftener]) → equalizer filters → effects ([EffectsStep]) → peak limiter. Takes 16-bit or float PCM with any
 * rate and channel count and always sends float, so boosts keep their detail until the limiter.
 *
 * A one-channel file plays with one channel, except while 8D is on: 8D moves the sound between the
 * ears, so the file's channel then goes to both ears and the steps work on two channels. Media3 fixes
 * the channel count at configure, so 8D switched on during such a file asks the sink to configure
 * again ([takeStereoSwitch]); the file stays on two channels until the next configure (the next song).
 *
 * It is always active, even with nothing to do (a bypass would need a reconfigure, which is a
 * gap in the music). New settings ([setSpec]) may come from any thread; the audio thread picks
 * them up at the next buffer and changes without a click: gains glide over [GAIN_RAMP_SECONDS] and
 * a new curve crossfades from the old one over [CURVE_CROSSFADE_SECONDS].
 *
 * [streamSongOf] says which song a new stream plays (see [SongLoudnessTracker]); [log] gets one
 * line per song; [onMonoChanged] hears on the audio thread whether the playing song is mono;
 * [onSongChanged] is called when [streamSong] changes, on the audio or the main thread.
 */
@OptIn(UnstableApi::class)
class SoundAudioProcessor(
    initialSpec: SoundChainSpec,
    private val streamSongOf: (StreamMetadata) -> StreamSong? = { null },
    private val log: (String) -> Unit = {},
    private val effects: EffectsStep? = null,
    private val onMonoChanged: (Boolean) -> Unit = {},
    private val onSongChanged: () -> Unit = {},
    private val softeningRule: SofteningRule = SofteningRule(),
) : BaseAudioProcessor() {
    @Volatile
    private var pendingSpec: SoundChainSpec = initialSpec
    private val playingSong = AtomicReference<StreamSong?>(null)

    /** The song of the newest stream, with the loudness it is levelled by. Any thread. */
    val streamSong: StreamSong? get() = playingSong.get()

    /** How fast the music plays: the delay's echoes keep the beat that is heard. */
    @Volatile
    private var speed = 1f

    @Volatile
    private var isSoundDropped = false

    private val isUnfreezeAsked = AtomicBoolean(false)

    /** Test switch only ([freezeForTest]): the audio thread spins in [queueInput] like a stuck step. */
    @Volatile
    private var isFrozenForTest = false

    // Everything below is used by the audio thread only.
    private var appliedSpec: SoundChainSpec? = null
    private var appliedSong: StreamSong? = null
    private var sampleRateHz = 0
    /** The channels this step sends (and works on); [inputChannelCount] or 2 for a one-channel file with 8D. */
    private var channelCount = 0
    private var inputChannelCount = 0
    private var isStereoSwitchAsked = false
    private var isFloatInput = false
    private var cascade = FilterCascade(emptyList(), 0)
    private var fadingFromCascade: FilterCascade? = null
    private var fadeFrames = 0
    private var fadeFramesDone = 0
    private var gain = GainRamp(0)
    private var softener: LoudPartSoftener? = null
    private var streamPeriodUid: Any? = null
    private var limiter: PeakLimiter? = null
    private var frame = DoubleArray(0)
    private var limitedFrame = DoubleArray(0)

    /** The stream ended and the limiter's last frames still have to go out. */
    private var isTailPending = false
    private val monoDetector = MonoDetector()
    private var monoCheckedSongId: Long? = null
    private var songForEffects = SongForEffects(EffectTargets.FALLBACK_BEAT_SECONDS, level = 1f, isMono = false)

    /** Plays with [spec] from the next buffer on. Any thread. */
    fun setSpec(spec: SoundChainSpec) {
        pendingSpec = spec
    }

    /** Plays with these effects from the next buffer on. Any thread. */
    fun setEffects(targets: EffectTargets) {
        effects?.setTargets(targets)
    }

    /** The speed the sink last applied to the sound steps (for the playback watchdog's log). */
    val speedInSoundStep: Float get() = speed

    /** The speed of the sound that follows the next flush (Sonic, before this step, changes it). */
    fun setSpeed(speed: Float) {
        this.speed = if (speed.isFinite() && speed > 0f) speed else 1f
    }

    /**
     * The sink threw away its sound (a seek, another song picked, stop): the next flush is a fresh
     * start. Without this call a flush goes on with the music (the next song of the queue, another
     * speed), and the effects' echoes ring on.
     */
    fun onSoundDropped() {
        isSoundDropped = true
    }

    /**
     * The playback thread seems stuck in a loop (see PlaybackWatchdog): the next call it makes into
     * this step throws [PlaybackUnfrozenException], which ends the loop and fails the playback,
     * so the player can be prepared again. Every loop of Media3's sound pipeline calls this step.
     * Any thread.
     */
    fun requestUnfreeze() {
        isUnfreezeAsked.set(true)
    }

    /** The playback thread ran again by itself: no need to break in. Any thread. */
    fun cancelUnfreeze() {
        isUnfreezeAsked.set(false)
    }

    /** Makes the audio thread spin in this step until [requestUnfreeze] (the freeze test switch). */
    fun freezeForTest() {
        isFrozenForTest = true
    }

    private fun throwIfUnfreezeAsked() {
        if (isUnfreezeAsked.getAndSet(false)) {
            isFrozenForTest = false
            throw PlaybackUnfrozenException()
        }
    }

    /** The player was released: frees what the effects hold. */
    fun release() {
        effects?.release()
    }

    /**
     * The playback service's own view of which song plays (a backup for streams whose start
     * didn't name the song). Ignored while the stream start has named a different song, which is
     * then the newer one: the stream start runs ahead of what is heard.
     */
    fun onSongPlaying(song: StreamSong) {
        val before = playingSong.getAndUpdate { current ->
            if (current == null || current.songId == song.songId) song else current
        }
        if (playingSong.get() != before) onSongChanged()
    }

    override fun onConfigure(inputAudioFormat: AudioFormat): AudioFormat {
        val encoding = inputAudioFormat.encoding
        if (encoding != C.ENCODING_PCM_16BIT && encoding != C.ENCODING_PCM_FLOAT) {
            throw UnhandledAudioFormatException(inputAudioFormat)
        }
        val isUpmixed = inputAudioFormat.channelCount == 1 && effects?.isStereoWanted == true
        val channels = if (isUpmixed) STEREO else inputAudioFormat.channelCount
        return AudioFormat(inputAudioFormat.sampleRate, channels, C.ENCODING_PCM_FLOAT)
    }

    /**
     * True once when 8D is on, the file has one channel and this step still sends one: the sink must
     * configure again so the sound goes out on two channels. The sink's thread (the playback thread).
     */
    fun takeStereoSwitch(): Boolean {
        if (isStereoSwitchAsked || inputChannelCount != 1 || channelCount != 1 || effects?.isStereoWanted != true) return false
        isStereoSwitchAsked = true
        return true
    }

    override fun onFlush(streamMetadata: StreamMetadata) {
        isTailPending = false
        // Media3 may flush before the first configure; there is nothing to prepare yet.
        if (inputAudioFormat == AudioFormat.NOT_SET) return
        prepareFor(inputAudioFormat, outputAudioFormat.channelCount)
        streamSongOf(streamMetadata)?.let { if (playingSong.getAndSet(it) != it) onSongChanged() }
        // A flush is a fresh start (seek or new song): no old sound to glide from.
        applyPendingChanges()
        gain.jumpTo(targetGain())
        startMonoCheck()
        val isFresh = isSoundDropped
        isSoundDropped = false
        if (isFresh || !isSameSongGoingOn(streamMetadata)) softener?.reset()
        streamPeriodUid = streamMetadata.periodUid
        updateSongForEffects()
        effects?.start(sampleRateHz, channelCount, isFresh, songForEffects)
    }

    /**
     * A new speed starts a stream in the middle of a song: its loud part must stay turned down. The
     * same song once more (repeat) starts at the beginning, and its end must not turn that down.
     */
    private fun isSameSongGoingOn(stream: StreamMetadata): Boolean =
        stream.periodUid != null && stream.periodUid == streamPeriodUid && stream.positionOffsetUs >= SONG_START_US

    override fun onReset() {
        isTailPending = false
        sampleRateHz = 0
        channelCount = 0
        inputChannelCount = 0
        isStereoSwitchAsked = false
        appliedSpec = null
        appliedSong = null
        fadingFromCascade = null
        limiter = null
        softener = null
        streamPeriodUid = null
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        throwIfUnfreezeAsked()
        while (isFrozenForTest) throwIfUnfreezeAsked()
        val limiter = checkNotNull(limiter) { "Audio arrived before the first flush" }
        if (isTailPending) {
            // After the end of the stream the pipeline only asks for what is left.
            writeTail(limiter)
            return
        }
        applyPendingChanges()
        val frameCount = inputBuffer.remaining() / inputAudioFormat.bytesPerFrame
        if (frameCount == 0) return
        if (monoDetector.look(inputBuffer, inputAudioFormat.encoding)) onMonoChanged(monoDetector.isMono)
        updateSongForEffects()
        effects?.apply(songForEffects)
        val output = replaceOutputBuffer(frameCount * channelCount * Float.SIZE_BYTES)
        var framesLeft = frameCount
        while (framesLeft > 0 && effects != null && effects.isActive) {
            val frames = minOf(framesLeft, EffectsStep.FRAMES_PER_CALL)
            processWithEffects(effects, inputBuffer, frames, limiter, output)
            framesLeft -= frames
        }
        repeat(framesLeft) {
            readFrame(inputBuffer)
            processFrame()
            if (limiter.process(frame, limitedFrame)) writeFrame(output)
        }
        output.flip()
    }

    /** The same steps as without effects, but in blocks: the effects take many frames at once. */
    private fun processWithEffects(effects: EffectsStep, input: ByteBuffer, frames: Int, limiter: PeakLimiter, output: ByteBuffer) {
        val sound = effects.sound
        sound.clear()
        repeat(frames) {
            readFrame(input)
            processFrame()
            for (channel in 0 until channelCount) sound.putFloat(frame[channel].toFloat())
        }
        effects.process(frames)
        sound.flip()
        repeat(frames) {
            for (channel in 0 until channelCount) frame[channel] = sound.float.toDouble()
            if (limiter.process(frame, limitedFrame)) writeFrame(output)
        }
    }

    /** A new song is looked at afresh; a seek or a new speed keeps what is known. */
    private fun startMonoCheck() {
        val songId = playingSong.get()?.songId
        if (songId != null && songId == monoCheckedSongId) return
        monoCheckedSongId = songId
        monoDetector.startSong(sampleRateHz, inputChannelCount)
        onMonoChanged(monoDetector.isMono)
    }

    private fun updateSongForEffects() {
        val bpm = appliedSong?.bpm?.takeIf(SongTempoStore::isMusical)
        val songBeatSeconds = if (bpm == null) EffectTargets.FALLBACK_BEAT_SECONDS else (SECONDS_PER_MINUTE / bpm).toFloat()
        val beatSeconds = songBeatSeconds / speed
        val level = targetGain().toFloat()
        val known = songForEffects
        if (known.beatSeconds == beatSeconds && known.level == level && known.isMono == monoDetector.isMono) return
        songForEffects = SongForEffects(beatSeconds, level, monoDetector.isMono)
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

    override fun isEnded(): Boolean {
        throwIfUnfreezeAsked()
        return !isTailPending && super.isEnded()
    }

    override fun getOutput(): ByteBuffer {
        throwIfUnfreezeAsked()
        return super.getOutput()
    }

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

    /** One frame of the input into [frame]; a one-channel file's sample goes to both channels when upmixed. */
    private fun readFrame(input: ByteBuffer) {
        for (channel in 0 until inputChannelCount) frame[channel] = readSample(input)
        for (channel in inputChannelCount until channelCount) frame[channel] = frame[0]
    }

    /** A float file can hold samples that are no number: silence, or the filters and the limiter would never recover. */
    private fun readSample(input: ByteBuffer): Double {
        if (!isFloatInput) return input.short / PCM_16BIT_FULL_SCALE
        val sample = input.float
        return if (sample.isFinite()) sample.toDouble() else 0.0
    }

    private fun writeFrame(output: ByteBuffer) {
        for (channel in 0 until channelCount) output.putFloat(limitedFrame[channel].toFloat())
    }

    private fun processFrame() {
        val softener = softener
        val softenedBy = if (softener != null && softener.isActive) softener.next(frame) else 1.0
        val frameGain = gain.next() * softenedBy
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
    private fun prepareFor(format: AudioFormat, outputChannelCount: Int) {
        isFloatInput = format.encoding == C.ENCODING_PCM_FLOAT
        if (format.channelCount != inputChannelCount || outputChannelCount != channelCount) isStereoSwitchAsked = false
        if (softener == null || format.sampleRate != sampleRateHz || format.channelCount != inputChannelCount) {
            softener = LoudPartSoftener(format.sampleRate, format.channelCount, softeningRule)
        }
        inputChannelCount = format.channelCount
        if (format.sampleRate == sampleRateHz && outputChannelCount == channelCount) {
            fadingFromCascade = null
            cascade.reset()
            limiter?.reset()
            return
        }
        sampleRateHz = format.sampleRate
        channelCount = outputChannelCount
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
        appliedSpec?.let { softener?.set(it.isSofteningOn, it.targetLufs - levellingGainDb(it)) }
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
        return decibelsToGain(spec.preampDb + levellingGainDb(spec))
    }

    private fun levellingGainDb(spec: SoundChainSpec): Double {
        val loudness = appliedSong?.loudness ?: SongLevelling.loudnessOf(null, null)
        return SongLevelling.gainDb(spec.isLevellingOn, spec.targetLufs, loudness)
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

        /** A stream that starts before this is taken as the start of the song. */
        private const val SONG_START_US = 1_000_000L

        private const val SECONDS_PER_MINUTE = 60.0
        private const val STEREO = 2

        /** 16-bit samples run from −32768 to 32767. */
        private const val PCM_16BIT_FULL_SCALE = 32768.0

        /** Amplitude gain = 10^(dB / 20). */
        private const val DB_PER_AMPLITUDE_DECADE = 20.0

        fun decibelsToGain(gainDb: Double): Double = 10.0.pow(gainDb / DB_PER_AMPLITUDE_DECADE)
    }
}

/** Thrown on the playback thread to break a freeze ([SoundAudioProcessor.requestUnfreeze]). */
class PlaybackUnfrozenException : RuntimeException("Playback thread was frozen; the sound step broke the loop")
