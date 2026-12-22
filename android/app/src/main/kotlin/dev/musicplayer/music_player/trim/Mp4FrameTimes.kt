package dev.musicplayer.music_player.trim

import android.net.Uri
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.FileDataSource
import androidx.media3.exoplayer.source.BundledExtractorsAdapter
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.DiscardingTrackOutput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.SeekMap
import androidx.media3.extractor.TrackOutput
import java.io.EOFException
import java.io.File
import java.io.IOException

/**
 * How long an M4A plays by the times of its frames, read with the reader Media3 cuts it with. Not
 * by the length in its header, which can be wrong and which a file in fragments leaves out. Nothing
 * is decoded, so a frame that stops a decoder does not matter.
 */
@OptIn(UnstableApi::class)
internal class Mp4FrameTimes private constructor(private val file: File) : ExtractorOutput {
    private var firstUs = Long.MAX_VALUE
    private var lastUs = Long.MIN_VALUE
    private var places: SeekMap? = null

    override fun track(id: Int, type: Int): TrackOutput = if (type == C.TRACK_TYPE_AUDIO) AudioFrames() else DiscardingTrackOutput()

    override fun endTracks() = Unit

    override fun seekMap(seekMap: SeekMap) {
        places = seekMap
    }

    private inner class AudioFrames : TrackOutput by DiscardingTrackOutput() {
        override fun sampleMetadata(timeUs: Long, flags: Int, size: Int, offset: Int, cryptoData: TrackOutput.CryptoData?) = add(timeUs)
    }

    private fun add(timeUs: Long) {
        firstUs = minOf(firstUs, timeUs)
        lastUs = maxOf(lastUs, timeUs)
    }

    private fun read() {
        val reader = BundledExtractorsAdapter(DefaultExtractorsFactory())
        val source = FileDataSource()
        val uri = Uri.fromFile(file)
        val next = PositionHolder()
        try {
            while (next.position < file.length()) {
                source.open(DataSpec.Builder().setUri(uri).setPosition(next.position).build())
                reader.init(source, uri, emptyMap(), next.position, file.length(), this)
                var result = Extractor.RESULT_CONTINUE
                while (result == Extractor.RESULT_CONTINUE) result = reader.read(next)
                source.close()
                if (result == Extractor.RESULT_END_OF_INPUT) return
            }
        } catch (e: EOFException) {
            // The file is cut off, or a frame claims more bytes than there are: see addLastPlace.
        } finally {
            source.close()
            reader.release()
        }
        addLastPlace()
    }

    /** Reading stopped early: the last frame the file lists counts too, when its bytes are there. */
    private fun addLastPlace() {
        val last = places?.takeIf { it.isSeekable }?.let { it.getSeekPoints(it.durationUs).second } ?: return
        if (last.position < file.length()) add(last.timeUs)
    }

    companion object {
        /**
         * The time from the first frame to the start of the last one, so a frame less than all of
         * them (at most 64 ms). Encoder delay and padding may count. Throws [IOException] or
         * [TrimCutException] when the file is damaged so that the rest of its frames can't be found.
         */
        fun lengthMs(file: File): Long {
            val times = Mp4FrameTimes(file)
            try {
                times.read()
            } catch (e: RuntimeException) {
                // Media3's readers throw these too for boxes that make no sense.
                throw TrimCutException("Can't read the frames: $e")
            }
            if (times.lastUs < times.firstUs) throw TrimCutException("No frames")
            return (times.lastUs - times.firstUs) / MICROS_PER_MS
        }

        private const val MICROS_PER_MS = 1000L
    }
}
