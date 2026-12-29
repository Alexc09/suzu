package dev.musicplayer.music_player.fullbackup

import java.nio.channels.SeekableByteChannel

/**
 * Reads the list of files of a finished backup again and compares it with what was written, before the backup gets its
 * name. The songs' bytes are not read again: a restore compares them with their checksums.
 */
class FullBackupCheck(private val limits: ZipDirectoryLimits, private val maxMusicListBytes: Long) {
    /** Throws [UnreadableZipException] when [zip] is not exactly [written], or has a list of songs that no restore reads. */
    fun check(zip: SeekableByteChannel, written: WrittenBackup) {
        val found = ZipDirectory.read(zip, limits, FullBackupPlan.APP_FILES).entries
        if (found.size != written.files.size) throw damagedZip("${found.size} files instead of ${written.files.size}")
        if (written.files.any { it.name == MusicList.FILE_NAME && it.sizeBytes > maxMusicListBytes }) {
            throw UnreadableZipException(ZipProblem.TOO_LARGE, "The list of songs is too long")
        }
        found.forEachIndexed { index, entry ->
            val wanted = written.files[index]
            if (entry.problem != null || WrittenFile(entry.name, entry.sizeBytes, entry.crc32) != wanted) {
                throw damagedZip("File $index of the backup is not as it was written")
            }
        }
    }
}
