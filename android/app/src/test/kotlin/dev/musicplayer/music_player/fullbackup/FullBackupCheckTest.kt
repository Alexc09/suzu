package dev.musicplayer.music_player.fullbackup

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class FullBackupCheckTest {
    private val files = linkedMapOf(
        "backup.json" to madeUpBytes(1, 70_000),
        "music/Music/a.mp3" to madeUpBytes(2, 5_000),
        "music/Music/b.mp3" to madeUpBytes(3, 5_000),
        MusicList.FILE_NAME to madeUpBytes(4, 200),
    )
    private val zip = javaZip(files)
    private val written = files.map { (name, bytes) -> WrittenFile(name, bytes.size.toLong(), crcOf(bytes)) }

    private fun check(zip: ByteArray, files: List<WrittenFile> = written, maxListBytes: Long = MAX_LIST_BYTES) =
        FullBackupCheck(DIRECTORY_LIMITS, maxListBytes).check(BytesChannel(zip), WrittenBackup(files, MusicList(emptyList(), emptyList())))

    private fun problemOf(what: String, zip: ByteArray, files: List<WrittenFile> = written) =
        assertThrows(what, UnreadableZipException::class.java) { check(zip, files) }.problem

    @Test
    fun aWholeFileIsAccepted() = check(zip)

    @Test
    fun aListOfSongsThatNoRestoreReadsIsRefused() {
        check(zip, maxListBytes = 200)
        assertEquals(ZipProblem.TOO_LARGE, assertThrows(UnreadableZipException::class.java) { check(zip, maxListBytes = 199) }.problem)
    }

    @Test
    fun aCutFileIsRefused() {
        for (left in listOf(0, 1, zip.size / 2, zip.size - 23, zip.size - 1)) problemOf("$left bytes", zip.copyOf(left))
    }

    @Test
    fun aMissingOrOtherFileIsRefused() {
        assertEquals(ZipProblem.DAMAGED, problemOf("missing", javaZip(files - "music/Music/b.mp3")))
        fun changed(change: (WrittenFile) -> WrittenFile) = written.map { if (it.name.endsWith("b.mp3")) change(it) else it }
        assertEquals(ZipProblem.DAMAGED, problemOf("size", zip, changed { it.copy(sizeBytes = 4_999) }))
        assertEquals(ZipProblem.DAMAGED, problemOf("checksum", zip, changed { it.copy(crc32 = 1) }))
        assertEquals(ZipProblem.DAMAGED, problemOf("name", zip, changed { it.copy(name = "music/Music/c.mp3") }))
    }
}
