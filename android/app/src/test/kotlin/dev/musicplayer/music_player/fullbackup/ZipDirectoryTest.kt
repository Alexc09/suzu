package dev.musicplayer.music_player.fullbackup

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.Deflater
import kotlin.concurrent.thread

class ZipDirectoryTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val song = madeUpBytes(2, 5_000)

    private fun problemOf(zip: ByteArray, limits: ZipDirectoryLimits = DIRECTORY_LIMITS): ZipProblem =
        assertThrows(UnreadableZipException::class.java) { directoryOf(zip, limits) }.problem

    private fun problemOfName(name: String): ZipEntryProblem? =
        directoryOf(handMadeZip(HandMadeFile("backup.json"), HandMadeFile(name))).entries.last().problem

    @Test
    fun listsWhatJavaWrote() {
        val files = mapOf("backup.json" to madeUpBytes(1, 300), "music/Music/Café/曲.flac" to song, "music/a.ogg" to ByteArray(0))
        for (zip in listOf(javaZip(files), javaZip(files, Deflater.NO_COMPRESSION), javaZip(files, isStored = true))) {
            val directory = directoryOf(zip)
            assertEquals(files.keys.toList(), directory.entries.map { it.name })
            assertEquals(files.values.map { it.size.toLong() }, directory.entries.map { it.sizeBytes })
            assertEquals(files.values.map(::crcOf), directory.entries.map { it.crc32 })
            assertEquals(List(3) { null }, directory.entries.map { it.problem })
            assertEquals(directory.entries[1], directory.find("music/music/CAFE\u0301/曲.flac"))
            assertNull(directory.find("music/b.ogg"))
        }
    }

    @Test
    fun anEmptyZipHasNoFiles() {
        assertEquals(emptyList<ZipDirectoryEntry>(), directoryOf(zipEnd(0, 0, 0)).entries)
    }

    @Test
    fun moreThan65535Files() {
        val files = (1..70_000).associate { "music/Music/$it.mp3" to ByteArray(0) }
        val directory = directoryOf(javaZip(files, isStored = true))
        assertEquals(70_000, directory.entries.size)
        assertEquals("music/Music/70000.mp3", directory.entries.last().name)
        // Exactly the number that also means "look in the Zip64 part".
        assertEquals(65_535, directoryOf(javaZip(files.entries.take(65_535).associate { it.key to it.value })).entries.size)
    }

    @Test
    fun parentFolderNames() {
        for (name in listOf("../a.mp3", "music/../../a.mp3", "music/..", "music/./a.mp3", ".", "..", "music//a.mp3")) {
            assertEquals(name, ZipEntryProblem.BAD_NAME, problemOfName(name))
        }
        assertNull(problemOfName("music/..a/b...mp3"))
    }

    @Test
    fun absoluteNames() {
        for (name in listOf("/a.mp3", "/storage/emulated/0/a.mp3", "//a.mp3")) {
            assertEquals(name, ZipEntryProblem.BAD_NAME, problemOfName(name))
        }
    }

    @Test
    fun backslashNames() {
        for (name in listOf("..\\a.mp3", "music\\a.mp3", "music/a\\b.mp3", "music/a\u0000.mp3", "music/a\n.mp3", "music/\u007F.mp3")) {
            assertEquals(name, ZipEntryProblem.BAD_NAME, problemOfName(name))
        }
    }

    @Test
    fun tooLongNames() {
        assertNull(problemOfName("music/" + "a".repeat(255)))
        assertEquals(ZipEntryProblem.BAD_NAME, problemOfName("music/" + "a".repeat(256)))
        // Bytes count, not letters.
        assertEquals(ZipEntryProblem.BAD_NAME, problemOfName("music/" + "曲".repeat(86)))
        assertNull(problemOfName("a/".repeat(31) + "b"))
        assertEquals(ZipEntryProblem.BAD_NAME, problemOfName("a/".repeat(32) + "b"))
        assertEquals(ZipEntryProblem.BAD_NAME, problemOfName(""))
    }

    @Test
    fun aNameThatIsNoTextIsBad() {
        val zip = handMadeZip(HandMadeFile("music/abc.mp3"), HandMadeFile("music/ok.mp3"))
        val broken = zip.copyOf()
        for (at in zip.indices.filter { zip.decodeAt(it, "abc") }) broken[at] = 0xFF.toByte()
        assertEquals(listOf(ZipEntryProblem.BAD_NAME, null), directoryOf(broken).entries.map { it.problem })
    }

    private fun ByteArray.decodeAt(at: Int, text: String) = at + text.length <= size && String(this, at, text.length, Charsets.ISO_8859_1) == text

    @Test
    fun twoEntriesOneName() {
        val names = listOf("music/One.mp3", "music/one.mp3", "music/Café.mp3", "music/Cafe\u0301.mp3", "music/One.mp3", "music/two.mp3")
        val directory = directoryOf(handMadeZip(*names.map { HandMadeFile(it) }.toTypedArray()))
        val repeated = ZipEntryProblem.REPEATED_NAME
        assertEquals(listOf(null, repeated, null, repeated, repeated, null), directory.entries.map { it.problem })
        assertEquals(directory.entries[0], directory.find("music/one.mp3"))
    }

    @Test
    fun twoBackupJson() {
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("backup.json"), HandMadeFile("backup.json"))))
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("backup.json"), HandMadeFile("Backup.JSON"))))
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("music.json"), HandMadeFile("music.json"))))
    }

    @Test
    fun overlappingEntries() {
        // Two files that are the same bytes, and one that reaches into the next.
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("a"), HandMadeFile("b", headerOffset = 0))))
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("a", size = 11, packedSize = 11), HandMadeFile("b"))))
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("b"), HandMadeFile("a", size = 11, packedSize = 11))))
    }

    @Test
    fun offsetsOutsideTheFile() {
        for (offset in listOf(1L, 0x7FFFFFFFL, 0xFFFFFFF0L, Long.MAX_VALUE, -1L)) {
            val isZip64 = offset !in 0..0xFFFFFFFFL
            val file = HandMadeFile("a", headerOffset = offset, isZip64 = isZip64)
            assertEquals("$offset", ZipProblem.DAMAGED, problemOf(handMadeZip(file)))
        }
        for (size in listOf(Long.MAX_VALUE, -1L, 1L shl 40)) {
            assertEquals("$size", ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("a", size = size, packedSize = size, isZip64 = true))))
        }
        // "Look in the Zip64 part", which is not there.
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("a", size = 0xFFFFFFFFL, packedSize = 0xFFFFFFFFL))))
        val zip = handMadeZip(HandMadeFile("a"))
        val listBytes = 47L
        val listOffset = zip.size - 22 - listBytes
        val body = zip.copyOf(zip.size - 22)
        assertEquals(1, directoryOf(body + zipEnd(1, listBytes, listOffset)).entries.size)
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zipEnd(1, listBytes, listOffset + 1)))
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zipEnd(1, listBytes + 1, listOffset - 1)))
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zipEnd(1, 0xFFFFFFF0L, listOffset)))
    }

    @Test
    fun aZip64EndMustFit() {
        val zip = handMadeZip(HandMadeFile("a"))
        val body = zip.copyOf(zip.size - 22)
        val listOffset = body.size - 47L
        val allMoved = zipEnd(0xFFFF, 0xFFFFFFFFL, 0xFFFFFFFFL)
        assertEquals(1, directoryOf(body + zip64End(1, 47, listOffset) + allMoved).entries.size)
        assertEquals(1, directoryOf(body + zip64End(1, 47, listOffset) + zipEnd(1, 47, listOffset)).entries.size)
        // Two ends that say different things, and numbers that can't be.
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zip64End(1, 47, listOffset) + zipEnd(2, 47, listOffset)))
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zip64End(2, 47, listOffset) + allMoved))
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zip64End(-1, 47, listOffset) + allMoved))
        assertEquals(ZipProblem.DAMAGED, problemOf(body + zip64End(1, Long.MIN_VALUE, listOffset) + allMoved))
        assertEquals(ZipProblem.DAMAGED, problemOf(body + allMoved))
    }

    @Test
    fun tooManyEntries() {
        val zip = handMadeZip(HandMadeFile("a"), HandMadeFile("b"), HandMadeFile("c"))
        assertEquals(3, directoryOf(zip, DIRECTORY_LIMITS.copy(maxEntries = 3)).entries.size)
        assertEquals(ZipProblem.TOO_LARGE, problemOf(zip, DIRECTORY_LIMITS.copy(maxEntries = 2)))
        assertEquals(3, directoryOf(zip, DIRECTORY_LIMITS.copy(maxListBytes = 3 * 47)).entries.size)
        assertEquals(ZipProblem.TOO_LARGE, problemOf(zip, DIRECTORY_LIMITS.copy(maxListBytes = 3 * 47 - 1)))
    }

    @Test
    fun aWrongNumberOfEntries() {
        for (count in listOf(0, 1, 3, 60_000)) {
            assertEquals("$count", ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("a"), HandMadeFile("b"), entryCount = count)))
        }
    }

    @Test
    fun aLinkIsSkipped() {
        val directory = directoryOf(
            handMadeZip(
                HandMadeFile("music/link.mp3", unixMode = 0xA1FF),
                HandMadeFile("music/folder", unixMode = 0x41ED),
                HandMadeFile("music/", packed = ByteArray(0), unixMode = 0x41ED),
                HandMadeFile("music/one.mp3", unixMode = 0x81A4),
                // What zip writes for a file that it read from another program.
                HandMadeFile("music/two.mp3", unixMode = 0x1180),
            ),
        )
        assertEquals(listOf(ZipEntryProblem.LINK, ZipEntryProblem.FOLDER, ZipEntryProblem.FOLDER, null, null), directory.entries.map { it.problem })
    }

    @Test
    fun encryptedIsLeftOut() {
        val problems = directoryOf(
            handMadeZip(
                HandMadeFile("a", flags = 0x01),
                HandMadeFile("b", flags = 0x41),
                HandMadeFile("c", flags = 0x2000),
                HandMadeFile("d", method = 9),
                HandMadeFile("e", method = 99, size = 3),
                HandMadeFile("f", flags = 0x0800),
            ),
        ).entries.map { it.problem }
        val encrypted = ZipEntryProblem.ENCRYPTED
        assertEquals(listOf(encrypted, encrypted, encrypted, ZipEntryProblem.OTHER_METHOD, ZipEntryProblem.OTHER_METHOD, null), problems)
    }

    @Test
    fun aStoredFileWithTwoSizes() {
        assertEquals(ZipProblem.DAMAGED, problemOf(handMadeZip(HandMadeFile("a", size = 9))))
    }

    @Test
    fun cutInTheMiddle() {
        val zip = javaZip(mapOf("backup.json" to madeUpBytes(1, 300), "music/one.mp3" to song), isStored = true)
        for (size in 2 until zip.size) assertEquals("$size", ZipProblem.DAMAGED, problemOf(zip.copyOf(size)))
        assertEquals(ZipProblem.DAMAGED, problemOf(zip + 0))
    }

    @Test
    fun notAZip() {
        for (bytes in listOf(ByteArray(0), byteArrayOf(80), madeUpBytes(4, 21), madeUpBytes(4, 100_000))) {
            assertEquals(ZipProblem.NOT_A_ZIP, problemOf(bytes))
        }
    }

    @Test(timeout = 20_000)
    fun aPipeIsRefused() {
        val pipe = File(folder.root, "pipe")
        assertEquals(0, ProcessBuilder("mkfifo", pipe.path).start().waitFor())
        val zip = javaZip(mapOf("backup.json" to song))
        val writer = thread {
            try {
                FileOutputStream(pipe).use { it.write(zip) }
            } catch (e: java.io.IOException) {
                // The reader closed the pipe without reading, as it should.
            }
        }
        FileInputStream(pipe).use { input ->
            val refused = assertThrows(UnreadableZipException::class.java) { ZipDirectory.read(input.channel, DIRECTORY_LIMITS) }
            assertEquals(ZipProblem.NOT_SEEKABLE, refused.problem)
        }
        writer.join()
    }

    @Test
    fun aPackedFileThatCantBeThatLargeIsDamaged() {
        val packed = HandMadeFile("music/a.mp3", method = 8, size = Long.MAX_VALUE - 1, isZip64 = true)
        assertEquals(ZipProblem.DAMAGED, assertThrows(UnreadableZipException::class.java) { directoryOf(handMadeZip(packed)) }.problem)
        // The best that deflate can do with zeros.
        directoryOf(javaZip(mapOf("a" to ByteArray(50_000_000))))
    }
}
