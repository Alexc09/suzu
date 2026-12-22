package dev.musicplayer.music_player.trim

import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/**
 * Cuts a PCM or float WAV file: the `data` chunk keeps whole sample frames from the start to the
 * end time, every other chunk (`fmt `, `LIST`, `id3 `…) is copied as it is and in its place, a
 * `fact` chunk gets the new frame count, and the RIFF and data sizes are written again. Other
 * encodings (ADPCM, µ-law…) and RF64 files are refused, and files with sound outside the one
 * `data` chunk that players read: it would be lost, and nobody would have seen it.
 */
class WavCutter : SongCutter {

    private class Chunk(val id: String, val headerOffset: Long, val dataOffset: Long, val size: Long)

    override fun cut(source: File, target: File, range: TrimRange): CutLength {
        RandomAccessFile(source, "r").use { file ->
            val channel = file.channel
            val chunks = readChunks(channel)
            val format = chunks.firstOrNull { it.id == "fmt " } ?: throw TrimCutException("No fmt chunk")
            val data = chunks.firstOrNull { it.id == "data" } ?: throw TrimCutException("No data chunk")
            val fmt = read(channel, format.dataOffset, minOf(format.size, FMT_READ_BYTES.toLong()).toInt())
            if (fmt.limit() < 16) throw TrimCutException("Short fmt chunk")
            val formatTag = fmt.getShort(0).toInt() and 0xFFFF
            val isExtensiblePcmOrFloat = formatTag == FORMAT_EXTENSIBLE && fmt.limit() >= 26 &&
                (fmt.getShort(24).toInt() and 0xFFFF) in setOf(FORMAT_PCM, FORMAT_FLOAT)
            if (formatTag != FORMAT_PCM && formatTag != FORMAT_FLOAT && !isExtensiblePcmOrFloat) {
                throw TrimCutException("WAV encoding $formatTag is not PCM or float")
            }
            val sampleRate = fmt.getInt(4).toLong()
            val blockAlign = (fmt.getShort(12).toInt() and 0xFFFF).toLong()
            if (sampleRate <= 0 || blockAlign <= 0) throw TrimCutException("Bad WAV format")
            if (chunks.count { it.id == "data" } > 1) throw TrimCutException("More than one data chunk")
            val unreadBytes = channel.size() - chunks.last().let { it.dataOffset + it.size }
            if (unreadBytes * 1000 > SafeTrim.SHOWN_TOLERANCE_MS * sampleRate * blockAlign) {
                throw TrimCutException("$unreadBytes bytes after the last chunk")
            }
            val totalFrames = data.size / blockAlign
            fun frameAt(ms: Long) = (ms * sampleRate + 500) / 1000
            val startFrame = frameAt(range.startMs).coerceIn(0, totalFrames)
            val endFrame = (range.endMs?.let(::frameAt) ?: totalFrames).coerceIn(startFrame, totalFrames)
            val keptFrames = endFrame - startFrame
            val durationMs = keptFrames * 1000 / sampleRate
            if (durationMs < TrimRange.MIN_KEPT_MS) throw TrimTooShortException()
            val newDataSize = keptFrames * blockAlign
            FileOutputStream(target).use { out ->
                val output = out.channel
                output.write(ByteBuffer.allocate(12)) // RIFF header, written last
                for (chunk in chunks) {
                    when (chunk.id) {
                        "data" -> {
                            output.write(chunkHeader("data", newDataSize))
                            copy(channel, data.dataOffset + startFrame * blockAlign, newDataSize, output)
                            if (newDataSize % 2 == 1L) output.write(ByteBuffer.allocate(1))
                        }
                        "fact" -> {
                            val fact = read(channel, chunk.dataOffset, chunk.size.toInt())
                            if (fact.limit() >= 4) fact.putInt(0, keptFrames.toInt())
                            output.write(chunkHeader("fact", chunk.size))
                            output.write(fact)
                            if (chunk.size % 2 == 1L) output.write(ByteBuffer.allocate(1))
                        }
                        else -> {
                            copy(channel, chunk.headerOffset, 8 + chunk.size, output)
                            if (chunk.size % 2 == 1L) output.write(ByteBuffer.allocate(1))
                        }
                    }
                }
                val riffSize = output.position() - 8
                if (riffSize > UINT_MAX) throw TrimCutException("Too big for RIFF")
                val header = ByteBuffer.allocate(12).order(ByteOrder.LITTLE_ENDIAN)
                header.put("RIFF".toByteArray(Charsets.US_ASCII)).putInt(riffSize.toInt()).put("WAVE".toByteArray(Charsets.US_ASCII))
                header.flip()
                output.write(header, 0)
                out.flush()
                out.fd.sync()
            }
            return CutLength(durationMs, precisionMs = 0, songMs = totalFrames * 1000 / sampleRate)
        }
    }

    private fun readChunks(channel: FileChannel): List<Chunk> {
        val fileSize = channel.size()
        val riff = read(channel, 0, 12)
        if (riff.limit() < 12 || ascii(riff, 0) != "RIFF" || ascii(riff, 8) != "WAVE") {
            throw TrimCutException("Not a RIFF WAVE file")
        }
        val chunks = ArrayList<Chunk>()
        var position = 12L
        while (position + 8 <= fileSize) {
            val header = read(channel, position, 8)
            val id = ascii(header, 0)
            var size = header.getInt(4).toLong() and UINT_MAX
            // A data chunk written while recording may claim more (or 0xFFFFFFFF) than the file has.
            if (position + 8 + size > fileSize) {
                if (id != "data") break
                size = fileSize - position - 8
            }
            chunks += Chunk(id, position, position + 8, size)
            position += 8 + size
            if (size % 2 == 1L && !isPadMissing(channel, position)) position++
        }
        return chunks
    }

    /**
     * Some programs leave out the pad byte after a chunk of an odd size. Then a whole chunk starts
     * right at [at], and none starts one byte later, where it should.
     */
    private fun isPadMissing(channel: FileChannel, at: Long): Boolean =
        isChunkAt(channel, at) && !isChunkAt(channel, at + 1)

    /** Whether a chunk that fits in the file seems to start at [at]: its name is plain text. */
    private fun isChunkAt(channel: FileChannel, at: Long): Boolean {
        val header = read(channel, at, 8)
        return header.limit() == 8 && (0 until 4).all { header.get(it) in ' '.code..'~'.code } &&
            at + 8 + (header.getInt(4).toLong() and UINT_MAX) <= channel.size()
    }

    private fun chunkHeader(id: String, size: Long): ByteBuffer {
        val header = ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN)
        header.put(id.toByteArray(Charsets.US_ASCII)).putInt(size.toInt())
        header.flip()
        return header
    }

    private fun read(channel: FileChannel, at: Long, count: Int): ByteBuffer {
        val buffer = ByteBuffer.allocate(count).order(ByteOrder.LITTLE_ENDIAN)
        var position = at
        while (buffer.hasRemaining()) {
            val read = channel.read(buffer, position)
            if (read <= 0) break
            position += read
        }
        buffer.flip()
        return buffer
    }

    private fun ascii(buffer: ByteBuffer, at: Int): String =
        String(ByteArray(4) { buffer.get(at + it) }, Charsets.US_ASCII)

    private fun copy(source: FileChannel, from: Long, count: Long, target: FileChannel) {
        var done = 0L
        while (done < count) {
            val moved = source.transferTo(from + done, count - done, target)
            if (moved <= 0) throw TrimCutException("The file ended early")
            done += moved
        }
    }

    private companion object {
        const val FORMAT_PCM = 1
        const val FORMAT_FLOAT = 3
        const val FORMAT_EXTENSIBLE = 0xFFFE
        const val FMT_READ_BYTES = 40
        const val UINT_MAX = 0xFFFFFFFFL
    }
}
