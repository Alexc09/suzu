package dev.musicplayer.music_player.songfile

import kotlin.math.PI
import kotlin.math.sin

/** Made-up songs for the tests of saving a song as a file. */
object SongFileSounds {
    const val RATE_HZ = 44_100

    /** [samples] in pieces, like a decoder: one array for all pieces, the last one shorter. */
    fun songOf(samples: FloatArray, channels: Int = 2, rateHz: Int = RATE_HZ, framesPerPiece: Int = 4_410) = SongSoundSource { onPiece ->
        val piece = FloatArray(framesPerPiece * channels)
        var at = 0
        while (at < samples.size) {
            val count = minOf(piece.size, samples.size - at)
            samples.copyInto(piece, 0, at, at + count)
            onPiece(SoundPiece(piece, count / channels, channels, rateHz))
            at += count
        }
    }

    /** Two tones, another one in each ear, so mixed-up channels are found. */
    fun stereoSong(seconds: Double, rateHz: Int = RATE_HZ, amplitude: Double = 0.4) = FloatArray((seconds * rateHz).toInt() * 2) { i ->
        (amplitude * sin(2 * PI * (if (i % 2 == 0) 440.0 else 610.0) * (i / 2) / rateHz)).toFloat()
    }

    /** How often a second the sound of channel [channel] rises through zero, in the frames given. */
    fun frequencyHz(samples: FloatArray, channel: Int, fromFrame: Int, toFrame: Int, channels: Int = 2, rateHz: Int = RATE_HZ): Double {
        val rises = (fromFrame + 1 until toFrame).count { samples[(it - 1) * channels + channel] < 0 && samples[it * channels + channel] >= 0 }
        return rises * rateHz.toDouble() / (toFrame - fromFrame)
    }
}

/** Keeps what the pipeline writes. */
class CollectingSink : SongSoundSink {
    private var kept = FloatArray(1024)
    private var count = 0
    var sampleRateHz = 0
    var channels = 0
    val samples: FloatArray get() = kept.copyOf(count)
    val frames: Int get() = count / channels

    override fun start(sampleRateHz: Int, channels: Int) {
        check(this.channels == 0) { "Started twice" }
        this.sampleRateHz = sampleRateHz
        this.channels = channels
    }

    override fun write(samples: FloatArray, frames: Int) {
        check(channels > 0 && frames > 0) { "$frames frames with $channels channels" }
        val added = frames * channels
        if (count + added > kept.size) kept = kept.copyOf(maxOf(kept.size * 2, count + added))
        samples.copyInto(kept, count, 0, added)
        count += added
    }
}
