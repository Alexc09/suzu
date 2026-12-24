package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.analysis.FloatSink
import dev.musicplayer.music_player.analysis.chords.SincResampler

/**
 * [source] at the rate that [rateFor] gives for its own; at the same rate its pieces pass as they are. Each channel has
 * its own [SincResampler]: flat up to 0.9 of the lower rate's highest tone, and nothing mirrored above it.
 */
class ResampledSound(private val source: SongSoundSource, private val rateFor: (Int) -> Int) : SongSoundSource {
    override fun read(onPiece: (SoundPiece) -> Unit) {
        var resampling: Resampling? = null
        var songFormat: Pair<Int, Int>? = null
        var formatChange: SongSoundException? = null
        try {
            source.read { piece ->
                val format = piece.sampleRateHz to piece.channels
                // Here, not by the new rates: a song may change from 44.1 to 22.05 kHz, and both become 44.1.
                if (format != (songFormat ?: format)) {
                    val change = SongSoundException(SongSoundException.Reason.FORMAT_CHANGED, "The song changed its format")
                    formatChange = change
                    throw change
                }
                songFormat = format
                val rateHz = rateFor(piece.sampleRateHz)
                if (rateHz == piece.sampleRateHz) {
                    onPiece(piece)
                } else {
                    (resampling ?: Resampling(piece, rateHz, onPiece).also { resampling = it }).add(piece)
                }
            }
        } catch (e: Exception) {
            // The decoder may have wrapped it into its own error.
            throw formatChange ?: e
        }
        resampling?.finish()
    }

    private class Resampling(first: SoundPiece, private val rateHz: Int, private val onPiece: (SoundPiece) -> Unit) {
        private val channels = List(first.channels) { Channel(first.sampleRateHz, rateHz) }
        private val one = FloatArray(FRAMES_AT_ONCE)
        private var together = FloatArray(0)

        fun add(piece: SoundPiece) {
            var frame = 0
            while (frame < piece.frames) {
                val frames = minOf(FRAMES_AT_ONCE, piece.frames - frame)
                channels.forEachIndexed { index, channel ->
                    for (i in 0 until frames) one[i] = piece.samples[(frame + i) * piece.channels + index]
                    channel.resampler.push(one, frames)
                }
                send()
                frame += frames
            }
        }

        fun finish() {
            channels.forEach { it.resampler.finish() }
            send()
        }

        /** Every channel got as many samples, so every channel gave as many. */
        private fun send() {
            val frames = channels.first().count
            if (frames == 0) return
            if (together.size < frames * channels.size) together = FloatArray(frames * channels.size)
            channels.forEachIndexed { index, channel ->
                for (i in 0 until frames) together[i * channels.size + index] = channel.samples[i]
                channel.count = 0
            }
            onPiece(SoundPiece(together, frames, channels.size, rateHz))
        }
    }

    /** One channel's new samples since the last [Resampling.send]. */
    private class Channel(songRateHz: Int, rateHz: Int) {
        var samples = FloatArray(0)
        var count = 0
        val resampler = SincResampler(
            songRateHz,
            rateHz,
            sink = FloatSink { more, moreCount ->
                if (count + moreCount > samples.size) samples = samples.copyOf(count + moreCount)
                more.copyInto(samples, count, 0, moreCount)
                count += moreCount
            },
        )
    }

    private companion object {
        /** However long the decoder's pieces are, only this much more is held. */
        const val FRAMES_AT_ONCE = 4096
    }
}
