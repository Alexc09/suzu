package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.trim.HighBitFirstCrc
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel
import java.nio.channels.FileLock
import java.nio.channels.ReadableByteChannel
import java.nio.channels.WritableByteChannel

/** A file in memory. The disk is full after [room] bytes. With [keeps] false it only counts, for long songs. */
class MadeUpFile(private val room: Long = Long.MAX_VALUE, private val keeps: Boolean = true) : FileChannel() {
    private var kept = ByteArray(0)
    private var size = 0L
    private var at = 0L

    /** What was written at a place before the file's end. */
    var overwritten = 0
        private set

    val bytes: ByteArray get() = kept.copyOf(size.toInt())

    override fun write(src: ByteBuffer): Int = write(src, at).also { at += it }

    override fun write(src: ByteBuffer, position: Long): Int {
        // A real file may take only a part of what it gets.
        val count = minOf(src.remaining(), MOST_BYTES_PER_WRITE)
        if (position + count > room) throw IOException("No space left on device")
        if (position < size) overwritten += count
        if (keeps) {
            val end = (position + count).toInt()
            if (end > kept.size) kept = kept.copyOf(maxOf(end, kept.size * 2))
            src.get(kept, position.toInt(), count)
        } else {
            src.position(src.position() + count)
        }
        size = maxOf(size, position + count)
        return count
    }

    override fun position(): Long = at
    override fun position(newPosition: Long): FileChannel = apply { at = newPosition }
    override fun size(): Long = size
    override fun implCloseChannel() = Unit

    override fun read(dst: ByteBuffer): Int = notNeeded()
    override fun read(dsts: Array<out ByteBuffer>, offset: Int, length: Int): Long = notNeeded()
    override fun read(dst: ByteBuffer, position: Long): Int = notNeeded()
    override fun write(srcs: Array<out ByteBuffer>, offset: Int, length: Int): Long = notNeeded()
    override fun truncate(size: Long): FileChannel = notNeeded()
    override fun force(metaData: Boolean): Unit = notNeeded()
    override fun transferTo(position: Long, count: Long, target: WritableByteChannel): Long = notNeeded()
    override fun transferFrom(src: ReadableByteChannel, position: Long, count: Long): Long = notNeeded()
    override fun map(mode: MapMode, position: Long, size: Long): MappedByteBuffer = notNeeded()
    override fun lock(position: Long, size: Long, shared: Boolean): FileLock = notNeeded()
    override fun tryLock(position: Long, size: Long, shared: Boolean): FileLock = notNeeded()

    private fun notNeeded(): Nothing = throw UnsupportedOperationException()

    private companion object {
        const val MOST_BYTES_PER_WRITE = 5_000
    }
}

/** What goes wrong in a [MadeUpFlacCodec]. */
enum class CodecFault { NONE, HANGS, REPEATS_HEADER_FOREVER, NEVER_ENDS, ENDS_EARLY, NO_HEADER, WRONG_BITS, KEEPS_LAST_FRAME, SKIPS_A_FRAME, NOT_A_FRAME }

/**
 * Makes real FLAC frames without compression, and behaves like Android's encoders: the header comes twice, a frame
 * comes once its block and one sample more are in, there are few places for input and output, and when one input
 * makes two frames, they land on each other and the first is lost.
 */
class MadeUpFlacCodec(
    private val sampleRateHz: Int,
    private val channels: Int,
    private val bits: SampleBits,
    private val fault: CodecFault = CodecFault.NONE,
    inputBytes: Int = 1152 * 2 * 4,
) : SoundCodec {
    private class Output(val bytes: ByteArray, val isHeader: Boolean, val isEnd: Boolean)

    private val input = ByteBuffer.allocateDirect(inputBytes).order(ByteOrder.nativeOrder())
    private val outputs = ArrayDeque<Output>()
    private val held = IntArray((BLOCK_FRAMES + inputBytes) * channels)
    private var heldFrames = 0
    private var frameNumber = 0
    private var isInputGiven = false
    private var isEndQueued = false
    val inputTimesUs = ArrayList<Long>()
    var closed = 0
        private set

    /** Only moves when somebody waits, so a test of a hanging encoder takes no time. */
    var nowNs = 0L
        private set

    init {
        if (fault != CodecFault.NO_HEADER) repeat(2) { outputs += Output(header(), isHeader = true, isEnd = false) }
    }

    override fun freeInput(waitUs: Long): ByteBuffer? {
        checkUsable()
        if (outputs.size >= MOST_OUTPUTS || fault == CodecFault.HANGS) {
            nowNs += waitUs * 1_000
            return null
        }
        isInputGiven = true
        return input.apply { clear() }
    }

    override fun queue(bytes: Int, timeUs: Long, isEnd: Boolean) {
        checkUsable()
        check(isInputGiven) { "Queued without a buffer" }
        isInputGiven = false
        inputTimesUs += timeUs
        input.flip()
        check(input.limit() == bytes) { "$bytes bytes announced, ${input.limit()} put in" }
        while (input.hasRemaining()) {
            repeat(channels) { held[heldFrames * channels + it] = nextSample() }
            heldFrames++
        }
        var frame: ByteArray? = null
        while (heldFrames > BLOCK_FRAMES) frame = nextFrame(BLOCK_FRAMES)
        if (fault == CodecFault.SKIPS_A_FRAME && frameNumber == 2) frame = null
        if (fault == CodecFault.NOT_A_FRAME && frame != null) frame = ByteArray(100) { 5 }
        frame?.let { outputs += Output(it, isHeader = false, isEnd = false) }
        if (isEnd) end()
        if (fault == CodecFault.ENDS_EARLY && frameNumber == 1) outputs += Output(ByteArray(0), isHeader = false, isEnd = true)
    }

    private fun end() {
        isEndQueued = true
        if (fault == CodecFault.NEVER_ENDS) return
        val last = if (heldFrames > 0 && fault != CodecFault.KEEPS_LAST_FRAME) nextFrame(heldFrames) else ByteArray(0)
        outputs += Output(last, isHeader = false, isEnd = true)
    }

    override fun takeOutput(waitUs: Long, onBytes: (ByteBuffer, Boolean) -> Unit): SoundCodec.Output {
        checkUsable(isInput = false)
        if (fault == CodecFault.REPEATS_HEADER_FOREVER) {
            nowNs += 1_000_000
            return SoundCodec.Output.SOME
        }
        val output = outputs.removeFirstOrNull()
        if (output == null) {
            nowNs += waitUs * 1_000
            return SoundCodec.Output.NOTHING_YET
        }
        // Not at the buffer's start, as MediaCodec may do it.
        val buffer = ByteBuffer.allocate(output.bytes.size + 3).position(3) as ByteBuffer
        buffer.put(output.bytes).position(3)
        if (output.bytes.isNotEmpty()) onBytes(buffer, output.isHeader)
        return if (output.isEnd) SoundCodec.Output.END else SoundCodec.Output.SOME
    }

    override fun close() {
        closed++
    }

    private fun checkUsable(isInput: Boolean = true) {
        check(closed == 0) { "Used after close" }
        check(!isInput || !isEndQueued) { "Input after the end" }
    }

    private fun nextSample(): Int {
        if (bits == SampleBits.SIXTEEN) return input.getShort().toInt()
        val sample = input.getFloat().toDouble() * (1 shl 23)
        check(sample == Math.rint(sample) && sample in -8388608.0..8388607.0) { "$sample is no 24-bit sample" }
        return sample.toInt()
    }

    private fun header(): ByteArray {
        val bitsWritten = if (fault == CodecFault.WRONG_BITS) 20 else bits.count
        val info = ByteBuffer.allocate(34).putShort(BLOCK_FRAMES.toShort()).putShort(BLOCK_FRAMES.toShort()).put(ByteArray(6))
            .putLong((sampleRateHz.toLong() shl 44) or ((channels - 1L) shl 41) or ((bitsWritten - 1L) shl 36))
        // STREAMINFO, then a comment block, as libFLAC writes them.
        return "fLaC".toByteArray() + byteArrayOf(0, 0, 0, 34) + info.array() + byteArrayOf(0x84.toByte(), 0, 0, 2, 1, 1)
    }

    private fun nextFrame(frames: Int): ByteArray {
        val out = ByteArrayOutputStream(frames * channels * bits.bytes + 20)
        out.write(byteArrayOf(0xFF.toByte(), 0xF8.toByte(), 0x70, ((channels - 1) shl 4).toByte()))
        out.write(String(Character.toChars(frameNumber)).toByteArray())
        out.write((frames - 1) shr 8)
        out.write(frames - 1)
        out.write(HighBitFirstCrc.FLAC_HEADER.of(out.toByteArray()))
        for (channel in 0 until channels) {
            out.write(0x02)
            for (i in 0 until frames) for (shift in bits.count - 8 downTo 0 step 8) out.write(held[i * channels + channel] shr shift)
        }
        val crc = HighBitFirstCrc.FLAC_FRAME.of(out.toByteArray())
        out.write(crc shr 8)
        out.write(crc)
        held.copyInto(held, 0, frames * channels, heldFrames * channels)
        heldFrames -= frames
        frameNumber++
        return out.toByteArray()
    }

    companion object {
        const val BLOCK_FRAMES = 4096
        private const val MOST_OUTPUTS = 3

        /** The interleaved samples of a FLAC of this codec whose sound starts at byte 42. */
        fun samplesOf(flac: ByteArray, channels: Int, bits: SampleBits): IntArray {
            val samples = ArrayList<Int>()
            var at = 42
            while (at < flac.size) {
                val lead = flac[at + 4].toInt() and 0xFF
                at += 4 + if (lead < 0x80) 1 else Integer.numberOfLeadingZeros(lead.inv() shl 24)
                val frames = (((flac[at].toInt() and 0xFF) shl 8) or (flac[at + 1].toInt() and 0xFF)) + 1
                at += 3
                val soundAt = at
                for (i in 0 until frames) for (channel in 0 until channels) {
                    var value = 0
                    val sampleAt = soundAt + channel * (1 + frames * bits.bytes) + 1 + i * bits.bytes
                    for (b in 0 until bits.bytes) value = (value shl 8) or (flac[sampleAt + b].toInt() and 0xFF)
                    samples += (value shl (32 - bits.count)) shr (32 - bits.count)
                }
                at += channels * (1 + frames * bits.bytes) + 2
            }
            return samples.toIntArray()
        }
    }
}

/** What [Dither] makes of [samples], for comparing with a file. */
fun roundedOf(samples: FloatArray, bits: SampleBits) = IntArray(samples.size).also { Dither(bits).round(samples, 0, samples.size, it) }

/** Writes [samples] in pieces of [framesPerPiece], as different decoders cut them. */
fun SongEncoder.writeAll(samples: FloatArray, channels: Int, framesPerPiece: Int) {
    for (from in samples.indices step framesPerPiece * channels) {
        val piece = samples.copyOfRange(from, minOf(samples.size, from + framesPerPiece * channels))
        write(piece, piece.size / channels)
    }
}

/** Runs [work] on an hour of stereo sound in pieces, and returns by how much the memory grew after the first minute. */
fun heapGrowthInAnHour(sampleRateHz: Int, work: (FloatArray, Int) -> Unit): Long {
    fun heapBytes(): Long {
        repeat(3) { System.gc() }
        return Runtime.getRuntime().run { totalMemory() - freeMemory() }
    }
    val second = SongFileSounds.stereoSong(1.0, sampleRateHz)
    repeat(60) { work(second, sampleRateHz) }
    val atStart = heapBytes()
    repeat(59 * 60) { work(second, sampleRateHz) }
    return heapBytes() - atStart
}
