package dev.musicplayer.music_player.analysis

import dev.musicplayer.music_player.analysis.chords.BeatProgress
import dev.musicplayer.music_player.analysis.chords.BeatSound
import dev.musicplayer.music_player.analysis.chords.BeatsAndKey

/**
 * A sound inside libtempokey.so: resampled to 44.1 kHz as it comes and held there (4 bytes for each sample at 44.1 kHz),
 * not in the Java heap. It must be closed. Every call holds the lock, so a [close] from another thread waits for a
 * [detect] that runs, and nothing reaches the library after it.
 *
 * Throws [OutOfMemoryError] when the memory for [expectedFrames], or later for a block, is missing.
 */
class EssentiaSound(private val native: SoundCalls, sampleRate: Int, expectedFrames: Long) : TempoKeySound, BeatSound {
    /** 0 once it is freed. */
    private var handle = native.open(sampleRate, expectedFrames)
    private var isEmpty = true

    init {
        if (handle == 0L) throw OutOfMemoryError("No native memory for a sound of $expectedFrames samples")
    }

    @Synchronized
    override fun push(samples: FloatArray, from: Int, count: Int) {
        require(from >= 0 && count >= 0 && from <= samples.size - count) { "$count from $from is outside the ${samples.size} samples" }
        if (count == 0) return
        if (!native.push(open(), samples, from, count)) {
            close()
            throw OutOfMemoryError("No native memory for $count more samples of a sound")
        }
        isEmpty = false
    }

    @Synchronized
    override fun detect(): TempoKey? {
        val sound = open()
        if (isEmpty) return null
        val out = DoubleArray(3)
        val key = native.detect(sound, out) ?: return null
        return TempoKey(bpm = out[0], bpmConfidence = out[1], key = key, keyStrength = out[2])
    }

    @Synchronized
    override fun beats(progress: BeatProgress): BeatsAndKey? {
        val sound = open()
        if (isEmpty) return null
        val key = arrayOfNulls<String>(1)
        val beats = native.beats(sound, progress, key) ?: return null
        return BeatsAndKey(DoubleArray(beats.size) { beats[it].toDouble() }, key[0])
    }

    @Synchronized
    override fun close() {
        val sound = handle
        handle = 0L
        if (sound != 0L) native.free(sound)
    }

    private fun open(): Long = handle.also { check(it != 0L) { "The sound is closed" } }
}

/** Takes a sound and has no answers: for a phone without the library. */
object NoSound : TempoKeySound, BeatSound {
    override fun push(samples: FloatArray, from: Int, count: Int) {}
    override fun detect(): TempoKey? = null
    override fun beats(progress: BeatProgress): BeatsAndKey? = null
    override fun close() {}
}
