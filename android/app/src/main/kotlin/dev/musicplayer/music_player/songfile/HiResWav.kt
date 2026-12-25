package dev.musicplayer.music_player.songfile

import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/**
 * The sound of a WAV with more than 16 bits, read from the file itself: whole numbers of 24 or 32 bits, or floats of 32.
 * Android's own way ends with a decoder that may give 16 bits of it and call them float, and there is nothing to decode.
 */
internal class HiResWav private constructor(
    private val file: FileChannel,
    /** Those that hold sound: a sample of 32 bits can have 24 real ones. */
    val realBits: Int,
    private val isFloat: Boolean,
    private val sampleBytes: Int,
    private val channels: Int,
    private val sampleRateHz: Int,
    private val soundAt: Long,
    /** Null: the program that wrote the file did not know it yet, so the sound goes to the file's end. */
    private val declaredBytes: Long?,
) {
    private val frameBytes = channels * sampleBytes

    /** [onLength] comes first. A file that is cut off gives fewer frames than it declares. */
    fun read(onLength: (DeclaredLength) -> Unit, onPiece: (SoundPiece) -> Unit) {
        val soundEnd = declaredBytes?.let { soundAt + it } ?: file.size()
        onLength(DeclaredLength((soundEnd - soundAt) / frameBytes, isExact = true))
        val bytes = ByteBuffer.allocate(FRAMES_PER_PIECE * frameBytes).order(ByteOrder.LITTLE_ENDIAN)
        val samples = FloatArray(FRAMES_PER_PIECE * channels)
        var at = soundAt
        while (at < soundEnd) {
            bytes.clear().limit(minOf(bytes.capacity().toLong(), soundEnd - at).toInt())
            file.fill(bytes, at)
            val frames = bytes.limit() / frameBytes
            if (frames == 0) return
            for (i in 0 until frames * channels) samples[i] = sampleAt(bytes, i * sampleBytes)
            onPiece(SoundPiece(samples, frames, channels, sampleRateHz))
            at += frames * frameBytes
        }
    }

    private fun sampleAt(bytes: ByteBuffer, at: Int): Float = when {
        isFloat -> bytes.getFloat(at)
        sampleBytes == Int.SIZE_BYTES -> (bytes.getInt(at) / FULL_SCALE_32).toFloat()
        else -> ((bytes.get(at + 2).toInt() shl 16) or (bytes.getShort(at).toInt() and 0xFFFF)) / FULL_SCALE_24
    }

    companion object {
        private const val FRAMES_PER_PIECE = 4096
        private const val FULL_SCALE_24 = 8_388_608f
        private const val FULL_SCALE_32 = 2_147_483_648.0

        private const val RIFF_HEADER_BYTES = 12L
        private const val CHUNK_HEADER_BYTES = 8
        private const val SHORTEST_FMT_BYTES = 16
        private const val LONGEST_FMT_BYTES = 40
        private const val FORMAT_PCM = 1
        private const val FORMAT_FLOAT = 3
        private const val FORMAT_EXTENSIBLE = 0xFFFE
        private const val FLOAT_REAL_BITS = 24
        private const val NOT_KNOWN_YET = 0xFFFFFFFFL

        /** Null for a WAV of 16 bits or fewer, and for one that is not as expected: Android reads it then. */
        fun of(file: FileChannel): HiResWav? {
            var fmt: ByteBuffer? = null
            var at = RIFF_HEADER_BYTES
            while (true) {
                val header = file.read(at, CHUNK_HEADER_BYTES)
                if (header.limit() < CHUNK_HEADER_BYTES) return null
                val name = String(header.array(), 0, Int.SIZE_BYTES, Charsets.ISO_8859_1)
                val bytes = header.getInt(Int.SIZE_BYTES).toLong() and 0xFFFFFFFFL
                at += CHUNK_HEADER_BYTES
                when (name) {
                    "fmt " -> fmt = file.read(at, minOf(bytes, LONGEST_FMT_BYTES.toLong()).toInt())
                    "data" -> return if (bytes == 0L) null else fmt?.let { of(file, it, at, bytes.takeIf { it != NOT_KNOWN_YET }) }
                }
                at += bytes + bytes % 2
            }
        }

        private fun of(file: FileChannel, fmt: ByteBuffer, soundAt: Long, declaredBytes: Long?): HiResWav? {
            if (fmt.limit() < SHORTEST_FMT_BYTES) return null
            fun number(at: Int) = fmt.getShort(at).toInt() and 0xFFFF
            val isExtensible = number(0) == FORMAT_EXTENSIBLE
            if (isExtensible && fmt.limit() < LONGEST_FMT_BYTES) return null
            val format = if (isExtensible) number(24) else number(0)
            val channels = number(2)
            val sampleRateHz = fmt.getInt(4)
            val bits = number(14)
            // How many of them are used, from the highest on; 0 when the program did not say.
            val usedBits = if (isExtensible) number(18).takeIf { it in 1..bits } ?: bits else bits
            val isRight = when (format) {
                FORMAT_PCM -> bits == 24 || bits == 32
                FORMAT_FLOAT -> bits == 32
                else -> false
            } && channels > 0 && sampleRateHz > 0 && number(12) == channels * bits / Byte.SIZE_BITS
            val realBits = if (format == FORMAT_FLOAT) FLOAT_REAL_BITS else usedBits
            if (!isRight || realBits <= SampleBits.SIXTEEN.count) return null
            return HiResWav(file, realBits, format == FORMAT_FLOAT, bits / Byte.SIZE_BITS, channels, sampleRateHz, soundAt, declaredBytes)
        }
    }
}

/** Up to [count] bytes from [at] on; fewer only at the file's end. The file's own position stays. */
internal fun FileChannel.read(at: Long, count: Int): ByteBuffer =
    ByteBuffer.allocate(count).order(ByteOrder.LITTLE_ENDIAN).also { fill(it, at) }

/** Fills [bytes] from [at] on and makes it ready to be read; it is shorter then only at the file's end. */
@Throws(IOException::class)
private fun FileChannel.fill(bytes: ByteBuffer, at: Long) {
    var from = at
    while (bytes.hasRemaining()) {
        val read = read(bytes, from)
        if (read <= 0) break
        from += read
    }
    bytes.flip()
}
