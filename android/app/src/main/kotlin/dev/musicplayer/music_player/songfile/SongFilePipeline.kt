package dev.musicplayer.music_player.songfile

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.AudioProcessor.StreamMetadata
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi
import com.google.common.collect.ImmutableList
import dev.musicplayer.music_player.sound.EffectsEngine
import dev.musicplayer.music_player.sound.EffectsStep
import dev.musicplayer.music_player.sound.EndOnceSonicAudioProcessor
import dev.musicplayer.music_player.sound.NativeEffects
import dev.musicplayer.music_player.sound.SongLevelling
import dev.musicplayer.music_player.sound.SoundAudioProcessor
import dev.musicplayer.music_player.sound.StreamSong
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.CancellationException
import java.util.concurrent.Executors

/** A piece of a song: interleaved [samples] of [frames] frames. Read it before the next one comes: the array may be used again. */
class SoundPiece(val samples: FloatArray, val frames: Int, val channels: Int, val sampleRateHz: Int)

/** The song's decoder. Gives the whole song in pieces, in order. */
fun interface SongSoundSource {
    fun read(onPiece: (SoundPiece) -> Unit)
}

/** The new file's encoder. The array of [write] is used again after the call. */
interface SongSoundSink {
    /** Once, before the first [write]. The channels can be more than the song's (8D makes two of one). */
    fun start(sampleRateHz: Int, channels: Int)

    /** At least one frame of interleaved samples. */
    fun write(samples: FloatArray, frames: Int)
}

/** Why a song's sound can't be written into a new file. */
class SongSoundException(val reason: Reason, message: String) : Exception(message) {
    enum class Reason { TOO_MANY_CHANNELS, FORMAT_CHANGED, NO_SOUND }
}

/**
 * Runs a song through the player's own sound steps without a player, as fast as the phone can:
 * Sonic (speed and pitch), then [SoundAudioProcessor], in the order of
 * [SoundAudioProcessorChain][dev.musicplayer.music_player.sound.SoundAudioProcessorChain]. Skipping silence is left out:
 * it is a way of playing. The steps are new ones, so the player's sound is not touched.
 *
 * Echoes that are still sounding when the song ends ring out in the file ([SongFileTail]).
 *
 * The song is never whole in memory: it goes through in blocks of at most [FRAMES_PER_BLOCK] frames.
 * Call [run] once, on one background thread; it also frees what the effects hold.
 */
@OptIn(UnstableApi::class)
class SongFilePipeline(private val sound: SongFileSound, newEffects: () -> EffectsEngine = ::NativeEffects) {
    private val effectsWorker = Executors.newSingleThreadScheduledExecutor()
    private val sonic = SonicAudioProcessor()

    // The effects are given here and never changed: at its start the engine then builds all it needs by itself, the
    // reverb too. A later change would be built by the worker in real time, and this loop would run past it.
    private val soundStep = SoundAudioProcessor(
        sound.spec,
        streamSongOf = { StreamSong(SONG_ID, SongLevelling.loudnessOf(null, null), sound.bpm) },
        effects = EffectsStep(effectsWorker, sound.targets, newEffects),
    )

    // Two pipelines and not one, so that the song's exact end is known between the two.
    private val speedAndPitch = AudioProcessingPipeline(ImmutableList.of<AudioProcessor>(EndOnceSonicAudioProcessor(sonic)))
    private val soundSteps = AudioProcessingPipeline(ImmutableList.of<AudioProcessor>(soundStep))

    private var songFormat = AudioFormat.NOT_SET
    private var fileFormat = AudioFormat.NOT_SET
    private var block = ByteBuffer.allocateDirect(0)
    private var written = FloatArray(0)
    private var writtenFrames = 0L

    /** Frames given to [soundSteps]. As many come out of it, so at the song's end this is where the song ends in the file. */
    private var framesIntoSound = 0L
    private var tail: SongFileTail? = null
    private var isCancelled: () -> Boolean = { false }

    /**
     * Writes [source] with the sound into [sink] and returns the frames written. Asks [isCancelled] before each block;
     * once it says so, nothing more is written and a [CancellationException] comes out.
     */
    fun run(source: SongSoundSource, sink: SongSoundSink, isCancelled: () -> Boolean = { false }): Long =
        try {
            this.isCancelled = isCancelled
            writeAll(source, sink)
        } finally {
            soundStep.release()
            // Not shutdownNow: the release runs a moment later on this worker, and must still run.
            effectsWorker.shutdown()
        }

    private fun writeAll(source: SongSoundSource, sink: SongSoundSink): Long {
        readAll(source, sink)
        if (songFormat == AudioFormat.NOT_SET) throw SongSoundException(SongSoundException.Reason.NO_SOUND, "The song gave no sound")
        speedAndPitch.end { stopIfCancelled(); changeSound(it, sink) }
        val tailLength = SongFileTailLength.of(sound)
        if (tailLength == null) soundSteps.end { stopIfCancelled(); write(it, sink) } else ringOut(tailLength, sink)
        return writtenFrames
    }

    /**
     * The app's reader for Android's decoders wraps whatever is thrown while it hands out a piece into its own error.
     * So a cancel or a full disk is kept here, comes out as it was, and nothing is written after it.
     */
    private fun readAll(source: SongSoundSource, sink: SongSoundSink) {
        var ownFailure: Exception? = null
        try {
            source.read { piece ->
                ownFailure?.let { throw it }
                try {
                    take(piece, sink)
                } catch (e: Exception) {
                    ownFailure = e
                    throw e
                }
            }
        } catch (e: Exception) {
            throw ownFailure ?: e
        }
        ownFailure?.let { throw it }
    }

    /** Silence goes in until the echoes are over. What the limiter still holds then is after the file's end. */
    private fun ringOut(length: SongFileTailLength, sink: SongSoundSink) {
        val tail = SongFileTail(length, framesIntoSound - writtenFrames, fileFormat.sampleRate, fileFormat.channelCount)
        this.tail = tail
        val mostFrames = framesIntoSound + (MOST_SILENCE_SECONDS * fileFormat.sampleRate).toLong()
        while (!tail.isOver) {
            check(framesIntoSound < mostFrames) { "The sound steps took $MOST_SILENCE_SECONDS s of silence but did not give the song's end" }
            stopIfCancelled()
            block.clear()
            while (block.hasRemaining()) block.putFloat(0f)
            block.flip()
            changeSound(block, sink)
        }
    }

    private fun stopIfCancelled() {
        if (isCancelled()) throw CancellationException("Saving the song was cancelled")
    }

    private fun take(piece: SoundPiece, sink: SongSoundSink) {
        if (piece.frames == 0) return
        val format = AudioFormat(piece.sampleRateHz, piece.channels, C.ENCODING_PCM_FLOAT)
        if (songFormat == AudioFormat.NOT_SET) {
            start(format, sink)
        } else if (format != songFormat) {
            throw SongSoundException(SongSoundException.Reason.FORMAT_CHANGED, "The song changed from $songFormat to $format")
        }
        var frame = 0
        while (frame < piece.frames) {
            stopIfCancelled()
            val frames = minOf(FRAMES_PER_BLOCK, piece.frames - frame)
            block.clear()
            block.asFloatBuffer().put(piece.samples, frame * piece.channels, frames * piece.channels)
            block.limit(frames * format.bytesPerFrame)
            changeSpeedAndPitch(block, sink)
            frame += frames
        }
    }

    private fun start(format: AudioFormat, sink: SongSoundSink) {
        if (format.channelCount > MOST_CHANNELS) {
            throw SongSoundException(SongSoundException.Reason.TOO_MANY_CHANNELS, "The song has ${format.channelCount} channels")
        }
        songFormat = format
        block = ByteBuffer.allocateDirect(FRAMES_PER_BLOCK * format.bytesPerFrame).order(ByteOrder.nativeOrder())
        sonic.setSpeed(sound.playback.speed)
        sonic.setPitch(sound.playback.pitch)
        soundStep.setSpeed(sound.playback.speed)
        fileFormat = soundSteps.configure(speedAndPitch.configure(format))
        speedAndPitch.flush(StreamMetadata.DEFAULT)
        soundSteps.flush(StreamMetadata.DEFAULT)
        sink.start(fileFormat.sampleRate, fileFormat.channelCount)
    }

    private fun changeSpeedAndPitch(input: ByteBuffer, sink: SongSoundSink) {
        // At normal speed and pitch Sonic takes no part.
        if (!speedAndPitch.isOperational) return changeSound(input, sink)
        speedAndPitch.feed(input) { changeSound(it, sink) }
    }

    private fun changeSound(input: ByteBuffer, sink: SongSoundSink) {
        // Sonic changes neither the channels nor the kind of sample.
        framesIntoSound += input.remaining() / songFormat.bytesPerFrame
        soundSteps.feed(input) { write(it, sink) }
    }

    private fun write(output: ByteBuffer, sink: SongSoundSink) {
        val floats = output.asFloatBuffer()
        val count = floats.remaining()
        if (written.size < count) written = FloatArray(count)
        floats.get(written, 0, count)
        output.position(output.limit())
        val given = count / fileFormat.channelCount
        val frames = tail?.take(written, given) ?: given
        if (frames == 0) return
        sink.write(written, frames)
        writtenFrames += frames
    }

    companion object {
        /** About 0.1 s: small enough to stop soon, big enough that the calls cost nothing. */
        const val FRAMES_PER_BLOCK = 4096

        /** The sound step only compares ids, and one song goes through. */
        private const val SONG_ID = 0L

        /** The effects and Android's encoders take no more. */
        private const val MOST_CHANNELS = 2

        /** More than the longest tail and the limiter's delay together. */
        private const val MOST_SILENCE_SECONDS = SongFileTailLength.MOST_SECONDS + 1
    }
}
