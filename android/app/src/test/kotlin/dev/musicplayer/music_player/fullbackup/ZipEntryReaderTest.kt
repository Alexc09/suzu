package dev.musicplayer.music_player.fullbackup

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.channels.SeekableByteChannel
import java.util.zip.CRC32
import java.util.zip.Deflater
import kotlin.random.Random

class ZipEntryReaderTest {
    private val song = madeUpBytes(2, 700_000)

    private fun deflated(bytes: ByteArray): ByteArray {
        val deflater = Deflater(Deflater.DEFAULT_COMPRESSION, true).apply { setInput(bytes); finish() }
        val packed = ByteArray(bytes.size + 100)
        return packed.copyOf(deflater.deflate(packed)).also { deflater.end() }
    }

    /** What reading the only file gives: the problem, and the bytes that came before it. */
    private fun failureOf(file: HandMadeFile): Pair<ZipProblem, ByteArray> {
        val zip = handMadeZip(file)
        val got = ByteArrayOutputStream()
        val failure = assertThrows(UnreadableZipException::class.java) {
            ZipEntryReader(BytesChannel(zip)).open(directoryOf(zip).entries.single(), Long.MAX_VALUE).use { it.copyTo(got) }
        }
        return failure.problem to got.toByteArray()
    }

    private fun resource(name: String): ByteArray = checkNotNull(javaClass.getResourceAsStream("/fullbackup/$name")).use { it.readBytes() }

    @Test
    fun readsWhatJavaWrote() {
        val files = mapOf("backup.json" to madeUpBytes(1, 300), "music/曲.flac" to song, "music/empty.ogg" to ByteArray(0))
        for (zip in listOf(javaZip(files), javaZip(files, Deflater.NO_COMPRESSION), javaZip(files, isStored = true))) {
            val directory = directoryOf(zip)
            for ((name, content) in files) assertArrayEquals(content, readEntry(zip, directory.find(name)!!))
        }
    }

    @Test
    fun readsZipsOfOtherPrograms() {
        val files = mapOf(
            "backup.json" to madeUpBytes(1, 300),
            "music/Music/Pop/one.mp3" to madeUpBytes(2, 70_000),
            "music/Music/Café/曲.flac" to madeUpBytes(3, 40_000),
            "music/Download/empty.ogg" to ByteArray(0),
        )
        // Made by ditto and zip 3.0 (the same program as on Linux) of macOS, and by Python's zipfile.
        val names = listOf("mac-ditto", "mac-zip-deflated", "mac-zip-stored", "python-stored", "python-stored-zip64")
        for (name in names) {
            val zip = resource("$name.zip")
            val directory = directoryOf(zip)
            assertEquals(name, files.keys, directory.entries.filter { it.problem == null }.map { it.name }.toSet())
            for ((path, content) in files) assertArrayEquals("$name $path", content, readEntry(zip, directory.find(path)!!))
            if (name.startsWith("mac")) assertEquals(ZipEntryProblem.LINK, directory.find("music/link.mp3")!!.problem)
        }
        val streamed = resource("mac-zip-streamed-zip64.zip")
        assertArrayEquals(files["backup.json"], readEntry(streamed, directoryOf(streamed).entries.single()))
    }

    /** The last packed byte can stand for more than the caller's buffer has room for. */
    @Test
    fun readsWhatIsLeftAfterTheLastPackedByte() {
        val sizes = Random(1)
        val refused = (1..5_000).map { sizes.nextInt(1, 200_000) }.filter { size ->
            val zeros = ByteArray(size)
            val zip = handMadeZip(HandMadeFile("a", deflated(zeros), method = 8, size = size.toLong(), crc = crcOf(zeros)))
            val read = runCatching {
                ZipEntryReader(BytesChannel(zip)).open(directoryOf(zip).entries.single(), Long.MAX_VALUE).use { it.readBytes() }
            }
            read.getOrNull()?.contentEquals(zeros) != true
        }
        assertEquals(emptyList<Int>(), refused)
    }

    @Test
    fun unpacksToMoreThanStated() {
        val bomb = ByteArray(5_000_000)
        val (problem, got) = failureOf(HandMadeFile("a", deflated(bomb), method = 8, size = 1_000, crc = crcOf(bomb.copyOf(1_000))))
        assertEquals(ZipProblem.WRONG_SIZE, problem)
        assertTrue("${got.size}", got.size < 1_000)
        assertEquals(ZipProblem.WRONG_SIZE, failureOf(HandMadeFile("a", deflated(bomb), method = 8, size = 0, crc = 0)).first)
    }

    @Test
    fun wrongSize() {
        val file = HandMadeFile("a", deflated(song), method = 8, size = song.size + 1L, crc = crcOf(song))
        assertEquals(ZipProblem.WRONG_SIZE, failureOf(file).first)
    }

    @Test
    fun wrongChecksum() {
        val stored = failureOf(HandMadeFile("a", song, crc = crcOf(song) xor 1))
        assertEquals(ZipProblem.WRONG_CHECKSUM, stored.first)
        // The last bytes are held back, so nobody takes the file for whole.
        assertTrue(stored.second.size < song.size)
        val packed = HandMadeFile("a", deflated(song), method = 8, size = song.size.toLong(), crc = crcOf(song) xor 1)
        assertEquals(ZipProblem.WRONG_CHECKSUM, failureOf(packed).first)
        assertEquals(ZipProblem.WRONG_CHECKSUM, failureOf(HandMadeFile("a", ByteArray(0), crc = 5)).first)
    }

    @Test
    fun aFailureStays() {
        val zip = handMadeZip(HandMadeFile("a", song, crc = 0))
        val stream = ZipEntryReader(BytesChannel(zip)).open(directoryOf(zip).entries.single(), Long.MAX_VALUE)
        val buffer = ByteArray(song.size * 2)
        repeat(3) { assertThrows(UnreadableZipException::class.java) { while (stream.read(buffer) >= 0) Unit } }
    }

    @Test
    fun brokenPackedBytes() {
        val packed = deflated(song)
        fun problem(bytes: ByteArray) = failureOf(HandMadeFile("a", bytes, method = 8, size = song.size.toLong(), crc = crcOf(song))).first
        assertEquals(ZipProblem.DAMAGED, problem(packed.copyOf(packed.size / 2)))
        assertEquals(ZipProblem.DAMAGED, problem(packed + 0))
        assertEquals(ZipProblem.DAMAGED, problem(ByteArray(50) { -1 }))
        assertEquals(ZipProblem.DAMAGED, problem(ByteArray(0)))
    }

    @Test
    fun aHeaderThatDoesNotFit() {
        assertEquals(ZipProblem.DAMAGED, failureOf(HandMadeFile("a", localName = "b")).first)
        // A longer name in front of the bytes moves them into the list.
        assertEquals(ZipProblem.DAMAGED, failureOf(HandMadeFile("a", localName = "abc")).first)
        val zip = handMadeZip(HandMadeFile("a"))
        for (at in listOf(0, 8)) {
            val broken = zip.copyOf().also { it[at] = 8 }
            assertEquals(ZipProblem.DAMAGED, assertThrows(UnreadableZipException::class.java) { readEntry(broken, directoryOf(broken).entries.single()) }.problem)
        }
    }

    @Test
    fun moreThanTheLimitIsRefusedAtOnce() {
        val zip = handMadeZip(HandMadeFile("a", song))
        val entry = directoryOf(zip).entries.single()
        val reader = ZipEntryReader(BytesChannel(zip))
        val refused = assertThrows(UnreadableZipException::class.java) { reader.open(entry, song.size - 1L) }
        assertEquals(ZipProblem.TOO_LARGE, refused.problem)
        assertArrayEquals(song, reader.open(entry, song.size.toLong()).use(InputStream::readBytes))
    }

    @Test
    fun aFileWithAProblemIsNotOpened() {
        val zip = handMadeZip(HandMadeFile("../a"))
        assertThrows(IllegalArgumentException::class.java) { readEntry(zip, directoryOf(zip).entries.single()) }
    }

    @Test
    fun twoStreamsAtOnce() {
        val zip = javaZip(mapOf("a" to song, "b" to song.reversedArray()))
        val reader = ZipEntryReader(BytesChannel(zip), bufferBytes = 100)
        val (a, b) = directoryOf(zip).entries.map { reader.open(it, Long.MAX_VALUE) }
        for (at in song.indices.step(1_000)) {
            assertArrayEquals(song.copyOfRange(at, at + 1_000), a.readNBytes(1_000))
            assertArrayEquals(song.reversedArray().copyOfRange(at, at + 1_000), b.readNBytes(1_000))
        }
        assertEquals(-1, a.read())
        assertEquals(-1, b.read())
    }

    /** A zip of more than 4 GB that is nowhere: a huge song of one repeated block, and real bytes around it. */
    private class HugeZip(val songBytes: Long, val songCrc: Long) : SeekableByteChannel {
        private val huge = HandMadeFile("music/huge.wav", ByteArray(0), size = songBytes, packedSize = songBytes, crc = songCrc, isZip64 = true)
        private val small = HandMadeFile("music/small.mp3", madeUpBytes(5, 1_000), isZip64 = true)
        private val head = localHeader(huge)
        private val tail: ByteArray
        private var position = 0L

        init {
            val smallOffset = head.size + songBytes
            val body = localHeader(small) + small.packed
            val list = listRecord(huge, 0) + listRecord(small, smallOffset)
            tail = body + list + zip64End(2, list.size.toLong(), smallOffset + body.size) + zipEnd(2, list.size.toLong(), 0xFFFFFFFFL)
        }

        override fun size() = head.size + songBytes + tail.size
        override fun position() = position
        override fun position(newPosition: Long) = apply { position = newPosition }
        override fun read(into: ByteBuffer): Int {
            val songEnd = head.size + songBytes
            val (from, at, left) = when {
                position < head.size -> Triple(head, position, head.size - position)
                position < songEnd -> Triple(BLOCK, (position - head.size) % BLOCK.size, songEnd - position)
                position < size() -> Triple(tail, position - songEnd, size() - position)
                else -> return -1
            }
            val count = minOf(into.remaining().toLong(), left, from.size - at).toInt()
            into.put(from, at.toInt(), count)
            position += count
            return count
        }
        override fun write(from: ByteBuffer) = throw UnsupportedOperationException()
        override fun truncate(size: Long) = throw UnsupportedOperationException()
        override fun isOpen() = true
        override fun close() = Unit
    }

    @Test
    fun anEntryOver4GbReadsBack() {
        val blocks = 4_200
        val crc = CRC32().apply { repeat(blocks) { update(BLOCK) } }.value
        val zip = HugeZip(blocks.toLong() * BLOCK.size, crc)
        assertTrue(zip.songBytes > 0xFFFFFFFFL)
        val directory = ZipDirectory.read(zip, DIRECTORY_LIMITS)
        val huge = directory.find("music/huge.wav")!!
        assertEquals(zip.songBytes, huge.sizeBytes)
        var bytes = 0L
        ZipEntryReader(zip).open(huge, Long.MAX_VALUE).use { input ->
            val buffer = ByteArray(1024 * 1024)
            while (true) bytes += input.read(buffer).takeIf { it >= 0 } ?: break
        }
        assertEquals(zip.songBytes, bytes)
        val small = ZipEntryReader(zip).open(directory.find("music/small.mp3")!!, Long.MAX_VALUE).use { it.readBytes() }
        assertArrayEquals(madeUpBytes(5, 1_000), small)
    }

    private companion object {
        val BLOCK = madeUpBytes(6, 1024 * 1024)
    }
}
