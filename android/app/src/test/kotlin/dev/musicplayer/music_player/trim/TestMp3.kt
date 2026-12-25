package dev.musicplayer.music_player.trim

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Made-up MP3 files for the cutter tests: MPEG-1 Layer III, 44.1 kHz, 128 kbps, stereo frames of
 * 417 bytes (1152 samples, about 26.1 ms) whose body bytes from [NUMBER_AT] on all hold the frame's
 * number, so a test can tell which frames were kept. The bytes before that say that the frame needs
 * no bytes of the frames before it. Not playable audio; the cutter never decodes.
 */
object TestMp3 {
    const val FRAME_BYTES = 417
    val FRAME_HEADER = byteArrayOf(0xFF.toByte(), 0xFB.toByte(), 0x90.toByte(), 0x00)
    const val NUMBER_AT = 6
    const val ENCODER_DELAY = 576
    const val END_PADDING = 1000

    /** The frame nearest to [ms], as the cutter rounds it. */
    fun framesFor(ms: Long): Int = ((ms * 44100 + 500L * 1152) / (1000L * 1152)).toInt()

    fun frame(number: Int): ByteArray = ByteArray(FRAME_BYTES).also {
        FRAME_HEADER.copyInto(it)
        it.fill((number % 200 + 1).toByte(), NUMBER_AT, FRAME_BYTES)
    }

    /** [count] frames at 48 kHz (384 bytes each), as when another song was joined on. */
    fun framesAt48Khz(count: Int): ByteArray = file(
        *Array(count) {
            ByteArray(384) { if (it < NUMBER_AT) 0 else 1 }.also { byteArrayOf(0xFF.toByte(), 0xFB.toByte(), 0x94.toByte(), 0x00).copyInto(it) }
        },
    )

    fun id3v2(text: String): ByteArray {
        val body = text.toByteArray(Charsets.US_ASCII)
        val size = body.size
        val header = byteArrayOf(
            'I'.code.toByte(), 'D'.code.toByte(), '3'.code.toByte(), 4, 0, 0,
            ((size shr 21) and 0x7F).toByte(), ((size shr 14) and 0x7F).toByte(), ((size shr 7) and 0x7F).toByte(), (size and 0x7F).toByte(),
        )
        return header + body
    }

    fun id3v1(title: String): ByteArray = ByteArray(128).also {
        "TAG$title".toByteArray(Charsets.US_ASCII).copyInto(it)
    }

    /** An APEv2 tag with a header and a footer around [body]. */
    fun ape(body: String): ByteArray {
        val items = body.toByteArray(Charsets.US_ASCII)
        fun part(isHeader: Boolean): ByteArray = ByteBuffer.allocate(32).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("APETAGEX".toByteArray(Charsets.US_ASCII))
            putInt(2000)
            putInt(items.size + 32)
            putInt(1)
            putInt((1 shl 31) or (if (isHeader) 1 shl 29 else 0))
        }.array()
        return part(true) + items + part(false)
    }

    /** An Info (or Xing) frame with frames, bytes, TOC and quality fields and a LAME tag. */
    fun infoFrame(audioFrames: Int, tag: String = "Info"): ByteArray {
        val frame = ByteArray(FRAME_BYTES)
        FRAME_HEADER.copyInto(frame)
        val buffer = ByteBuffer.wrap(frame).order(ByteOrder.BIG_ENDIAN)
        var at = 36
        tag.toByteArray(Charsets.US_ASCII).copyInto(frame, at)
        buffer.putInt(at + 4, 0x0F)
        buffer.putInt(at + 8, audioFrames)
        buffer.putInt(at + 12, (audioFrames + 1) * FRAME_BYTES)
        for (i in 0 until 100) frame[at + 16 + i] = (i * 256 / 100).toByte()
        buffer.putInt(at + 116, 50)
        at += 120
        "LAME3.100".toByteArray(Charsets.US_ASCII).copyInto(frame, at)
        frame[at + 21] = (ENCODER_DELAY shr 4).toByte()
        frame[at + 22] = (((ENCODER_DELAY and 0xF) shl 4) or (END_PADDING shr 8)).toByte()
        frame[at + 23] = END_PADDING.toByte()
        buffer.putInt(at + 28, (audioFrames + 1) * FRAME_BYTES)
        return frame
    }

    /** A VBRI header frame (only its tag; the cutter does not read VBRI's own fields). */
    fun vbriFrame(): ByteArray = ByteArray(FRAME_BYTES).also {
        FRAME_HEADER.copyInto(it)
        "VBRI".toByteArray(Charsets.US_ASCII).copyInto(it, 36)
    }

    fun file(vararg parts: ByteArray): ByteArray = ByteArrayOutputStream().apply { parts.forEach { write(it) } }.toByteArray()

    fun frames(count: Int, junkAfter: Int = -1): ByteArray = ByteArrayOutputStream().apply {
        for (i in 0 until count) {
            write(frame(i))
            if (i == junkAfter) write(byteArrayOf(0x12, 0x34, 0xFF.toByte(), 0x00, 0x55))
        }
    }.toByteArray()
}
