package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem
import java.io.File
import java.io.IOException

/**
 * Changes one song's tags so the file is either fully saved or left as it was:
 * copy it into the cache twice (a backup and a work copy), edit the work copy, read it back and
 * check it (with TagLib and with Android's own media reader), write it over the song, check the
 * size; on any failure after the song's bytes were
 * touched, write the backup back. Temporary copies are always deleted, except a backup that
 * could not be put back, which moves to [rescueDir] so the old file is not lost.
 */
class SafeTagWrite(
    private val files: SongFileStore,
    private val writer: TagWriter,
    private val androidReader: AndroidAudioReader,
    private val workDir: File,
    private val rescueDir: File,
    private val freeBytes: () -> Long,
) {
    /**
     * Null when saved, else why the file was left as it was. [pictures], when not null, become
     * the file's only pictures (empty removes the cover); they are checked byte for byte.
     */
    fun write(mediaStoreId: Long, edits: Map<String, List<String>>, pictures: List<CoverPicture>? = null): TagFileProblem? {
        val song = files.find(mediaStoreId) ?: return TagFileProblem.FILE_NOT_FOUND
        val extension = TagFileRules.extensionOf(song.displayName)
        if (!TagFileRules.isSupportedFileType(song.displayName)) return TagFileProblem.UNSUPPORTED_FILE_TYPE
        if (!files.isStorageWritable(song)) return TagFileProblem.STORAGE_NOT_WRITABLE
        if (!TagFileRules.hasRoomForCopies(freeBytes(), song.sizeBytes)) return TagFileProblem.NOT_ENOUGH_SPACE
        workDir.mkdirs()
        val backup = File(workDir, "backup-$mediaStoreId.$extension")
        val work = File(workDir, "work-$mediaStoreId.$extension")
        var isBackupNeeded = false
        try {
            try {
                files.copyInto(song, backup)
                backup.copyTo(work, overwrite = true)
            } catch (e: IOException) {
                return TagFileProblem.READ_FAILED
            }
            val before = writer.read(work) ?: return TagFileProblem.READ_FAILED
            val androidLengthBeforeMs = androidReader.audioTrackLengthMs(backup)
            if (!writer.write(work, TagFileRules.merged(before.properties, edits), pictures)) {
                return TagFileProblem.WRITE_FAILED
            }
            val after = writer.read(work) ?: return TagFileProblem.VERIFY_FAILED
            if (!TagFileRules.readsBackAsExpected(before, after, edits, pictures)) return TagFileProblem.VERIFY_FAILED
            val androidLengthAfterMs = androidReader.audioTrackLengthMs(work)
            if (!TagFileRules.stillPlaysOnAndroid(androidLengthBeforeMs, androidLengthAfterMs)) {
                return TagFileProblem.VERIFY_FAILED
            }
            val writtenSize = try {
                files.overwrite(song, work)
            } catch (e: SecurityException) {
                // Opening for writing failed, so the song's bytes were not touched.
                return TagFileProblem.ACCESS_DENIED
            } catch (e: IOException) {
                -1L
            }
            if (writtenSize == work.length()) return null
            if (putBack(song, backup)) return TagFileProblem.WRITE_FAILED
            isBackupNeeded = true
            return TagFileProblem.RESTORE_FAILED
        } finally {
            work.delete()
            if (isBackupNeeded) {
                rescueDir.mkdirs()
                backup.renameTo(File(rescueDir, song.displayName))
            } else {
                backup.delete()
            }
        }
    }

    private fun putBack(song: SongFileInfo, backup: File): Boolean =
        try {
            files.overwrite(song, backup) == backup.length()
        } catch (e: IOException) {
            false
        } catch (e: SecurityException) {
            false
        }
}
