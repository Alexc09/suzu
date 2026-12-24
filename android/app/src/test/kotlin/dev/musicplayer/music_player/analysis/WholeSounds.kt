package dev.musicplayer.music_player.analysis

import dev.musicplayer.music_player.analysis.chords.BeatFinder
import dev.musicplayer.music_player.analysis.chords.BeatProgress
import dev.musicplayer.music_player.analysis.chords.BeatSound
import dev.musicplayer.music_player.analysis.chords.BeatsAndKey

/** Keeps all blocks of a sound in one array, for made-up detectors that look at the whole of it. */
abstract class WholeSound(expectedFrames: Long) : SongSound {
    protected var samples = FloatArray(expectedFrames.toInt())
        private set
    protected var count = 0
        private set
    private var isClosed = false

    override fun push(samples: FloatArray, from: Int, count: Int) {
        check(!isClosed) { "The sound is closed" }
        if (this.count + count > this.samples.size) this.samples = this.samples.copyOf(2 * (this.count + count))
        System.arraycopy(samples, from, this.samples, this.count, count)
        this.count += count
    }

    override fun close() {
        isClosed = true
        samples = FloatArray(0)
    }
}

/** A made-up detector that looks at the whole window: the first count of the samples. */
abstract class WholeSongDetector : TempoKeyDetector {
    override val version = 1

    abstract fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey?

    override fun openSound(sampleRate: Int, expectedFrames: Long): TempoKeySound =
        object : WholeSound(expectedFrames), TempoKeySound {
            override fun detect() = detect(samples, count, sampleRate)
        }
}

/** A made-up beat finder that looks at a whole piece: the first count of the samples. */
fun wholePieceFinder(find: (samples: FloatArray, count: Int, sampleRate: Int, progress: BeatProgress) -> BeatsAndKey?) =
    BeatFinder { sampleRate, expectedFrames ->
        object : WholeSound(expectedFrames), BeatSound {
            override fun beats(progress: BeatProgress) = find(samples, count, sampleRate, progress)
        }
    }
