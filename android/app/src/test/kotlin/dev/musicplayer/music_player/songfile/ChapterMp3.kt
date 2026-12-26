package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.trim.TestMp3
import java.nio.ByteBuffer

/** Made-up ID3 tags (version 2.3) with chapters, for the tests of what opens songs with Media3. */
object ChapterMp3 {
    /** Android ends the app at some thousand; the threads of a test may have more room. */
    private const val LEVELS = 60_000
    private const val HEADER_BYTES = 10

    /** A name, then the times and places of its start and end. */
    private val CHAPTER_START = byteArrayOf('a'.code.toByte(), 0) + ByteArray(16)

    /** A song with [LEVELS] chapters, each inside the one before. */
    fun nested(): ByteArray {
        val each = HEADER_BYTES + CHAPTER_START.size
        val frames = ByteBuffer.allocate(each * LEVELS)
        for (level in LEVELS downTo 1) frames.put(header("CHAP", each * level - HEADER_BYTES)).put(CHAPTER_START)
        return tag(frames.array()) + TestMp3.frames(50)
    }

    /** As an audiobook has them: a table of contents and three chapters with titles, then [frames]. */
    fun honestTag(vararg frames: ByteArray): ByteArray {
        val contents = frame("CTOC", "toc\u0000".toByteArray() + byteArrayOf(3, 3) + "c1\u0000c2\u0000c3\u0000".toByteArray())
        val chapters = (1..3).map {
            frame("CHAP", "c$it\u0000".toByteArray() + ByteArray(16) + frame("TIT2", "\u0000Chapter $it".toByteArray()))
        }
        return tag((listOf(contents) + chapters + frames).reduce(ByteArray::plus))
    }

    fun frame(name: String, content: ByteArray): ByteArray = header(name, content.size) + content

    private fun header(name: String, size: Int) = name.toByteArray() + ByteBuffer.allocate(6).putInt(size).array()

    private fun tag(frames: ByteArray): ByteArray {
        val size = ByteArray(4) { ((frames.size shr (7 * (3 - it))) and 0x7F).toByte() }
        return "ID3".toByteArray() + byteArrayOf(3, 0, 0) + size + frames
    }
}
