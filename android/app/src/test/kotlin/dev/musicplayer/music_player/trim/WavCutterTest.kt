package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** A made-up 8 kHz 16-bit stereo WAV: sample frame n holds n in both channels. */
class WavCutterTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val rate = 8000
    private val blockAlign = 4

    private fun chunk(id: String, body: ByteArray): ByteArray {
        val header = ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN).put(id.toByteArray()).putInt(body.size).array()
        return header + body + if (body.size % 2 == 1) byteArrayOf(0) else byteArrayOf()
    }

    private fun fmt(formatTag: Int = 1) = ByteBuffer.allocate(16).order(ByteOrder.LITTLE_ENDIAN)
        .putShort(formatTag.toShort()).putShort(2).putInt(rate).putInt(rate * blockAlign).putShort(blockAlign.toShort()).putShort(16).array()

    private fun pcm(frames: Int) = ByteBuffer.allocate(frames * blockAlign).order(ByteOrder.LITTLE_ENDIAN).apply {
        for (n in 0 until frames) repeat(2) { putShort(n.toShort()) }
    }.array()

    private val list = chunk("LIST", "INFOINAM made-up!".toByteArray())

    private fun wav(formatTag: Int = 1, frames: Int = rate * 10): ByteArray {
        val chunks = ByteArrayOutputStream().apply {
            write(chunk("fmt ", fmt(formatTag)))
            write(chunk("fact", ByteBuffer.allocate(4).order(ByteOrder.LITTLE_ENDIAN).putInt(frames).array()))
            write(chunk("data", pcm(frames)))
            write(list)
        }.toByteArray()
        val riff = ByteBuffer.allocate(12).order(ByteOrder.LITTLE_ENDIAN).put("RIFF".toByteArray()).putInt(chunks.size + 4).put("WAVE".toByteArray()).array()
        return riff + chunks
    }

    private fun cut(bytes: ByteArray, startMs: Long, endMs: Long?): Pair<ByteBuffer, Long> {
        val source = temp.newFile("in.wav").apply { writeBytes(bytes) }
        val target = File(temp.root, "out.wav")
        val durationMs = WavCutter().cut(source, target, TrimRange(startMs, endMs)).durationMs
        return ByteBuffer.wrap(target.readBytes()).order(ByteOrder.LITTLE_ENDIAN) to durationMs
    }

    @Test
    fun keepsTheFramesInTheRangeAndFixesEverySize() {
        val (out, durationMs) = cut(wav(), 1500, 7500)
        assertEquals(6000L, durationMs)
        assertEquals(out.limit() - 8, out.getInt(4))
        // fmt (8+16) then fact (8+4) then data.
        val fact = 12 + 24
        assertEquals(6 * rate, out.getInt(fact + 8))
        val data = fact + 12
        assertEquals("data", String(out.array(), data, 4))
        assertEquals(6 * rate * blockAlign, out.getInt(data + 4))
        assertEquals((1.5 * rate).toInt().toShort(), out.getShort(data + 8))
        assertEquals((7.5 * rate).toInt().minus(1).toShort(), out.getShort(data + 8 + (6 * rate - 1) * blockAlign))
        // The LIST chunk after the data stays, byte for byte.
        assertArrayEquals(list, out.array().copyOfRange(out.limit() - list.size, out.limit()))
    }

    @Test
    fun anUntouchedRangeGivesTheSameFile() {
        val bytes = wav()
        val (out, durationMs) = cut(bytes, 0, null)
        assertArrayEquals(bytes, out.array())
        assertEquals(10_000L, durationMs)
    }

    @Test
    fun keepsTheTagsAfterSoundOfAnOddSize() {
        // 8-bit mono: one byte per sample, so an odd number of them needs a pad byte.
        val format = fmt().also { it[2] = 1; it[12] = 1; it[14] = 8 }
        val sound = ByteArray(rate * 10 + 1) { 100 }
        val data = chunk("data", sound)
        for (dataChunk in listOf(data, data.copyOf(data.size - 1))) {
            temp.root.listFiles()!!.forEach { it.delete() }
            val chunks = chunk("fmt ", format) + dataChunk + list
            val riff = ByteBuffer.allocate(12).order(ByteOrder.LITTLE_ENDIAN)
                .put("RIFF".toByteArray()).putInt(chunks.size + 4).put("WAVE".toByteArray()).array()
            val (out, durationMs) = cut(riff + chunks, 1000, null)
            assertEquals(9000L, durationMs)
            assertEquals(out.limit() - 8, out.getInt(4))
            // With the pad byte in its place, whether the old file had it or not.
            assertEquals(12 + 24 + 8 + rate * 9 + 2 + list.size, out.limit())
            assertArrayEquals(list, out.array().copyOfRange(out.limit() - list.size, out.limit()))
        }
    }

    @Test
    fun refusesCompressedWavAndTooShortRanges() {
        assertThrows(TrimCutException::class.java) { cut(wav(formatTag = 2), 0, 5000) }
        temp.root.listFiles()!!.forEach { it.delete() }
        assertThrows(TrimTooShortException::class.java) { cut(wav(), 4000, 4500) }
    }

    @Test
    fun soundThatNoPlayerShowsIsNotDropped() {
        fun riff(vararg parts: ByteArray) = parts.reduce(ByteArray::plus).let {
            ByteBuffer.allocate(12).order(ByteOrder.LITTLE_ENDIAN).put("RIFF".toByteArray()).putInt(it.size + 4).put("WAVE".toByteArray()).array() + it
        }
        val format = chunk("fmt ", fmt())
        val rest = ByteArray(rate * blockAlign * 3) { -7 }
        for (endMs in listOf(3000L, null)) {
            // The data size in the header is too small: 3 s more sound follow.
            assertThrows(TrimCutException::class.java) { cut(riff(format, chunk("data", pcm(rate * 5)), rest), 1000, endMs) }
            File(temp.root, "in.wav").delete()
            assertThrows(TrimCutException::class.java) { cut(riff(format, chunk("data", pcm(rate * 5)), chunk("data", rest)), 1000, endMs) }
            File(temp.root, "in.wav").delete()
        }
        // A few odd bytes at the end are no sound.
        assertEquals(2000L, cut(riff(format, chunk("data", pcm(rate * 5)), rest.copyOf(100)), 1000, 3000).second)
    }
}
