package dev.musicplayer.music_player.zip

import android.net.Uri
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.IOException
import java.util.concurrent.CancellationException

enum class ZipProblem { FOLDER_UNAVAILABLE, NO_SPACE, TOO_LARGE, SONG_UNREADABLE, WRITE_FAILED }

/** [songName] is the name in the zip of the song that could not be read. */
class ZipFailedException(val problem: ZipProblem, val songName: String?, cause: Throwable?) :
    Exception(cause?.message ?: problem.name, cause)

/**
 * Saves one zip so that a whole file or none is left: the file is remembered before the first byte
 * is written, and deleted on any failure. Blocking.
 */
class SongZipExport(
    private val files: ZipFiles,
    private val unfinished: UnfinishedZip,
    private val writer: SongZipWriter = SongZipWriter(),
    private val freeBytes: (ParcelFileDescriptor) -> Long? = ::freeBytesOf,
) {
    /**
     * Returns the name the zip got. [onCopied] and [beforeFinish] may throw [CancellationException]
     * to stop, which comes out of here after the half file is deleted. After [beforeFinish] the zip
     * counts as saved.
     */
    fun save(
        target: ZipTarget,
        zipName: String,
        playlistFileName: String,
        playlistText: String,
        songs: List<ZipSource>,
        expectedBytes: Long,
        beforeFinish: () -> Unit = {},
        onCopied: (Long) -> Unit,
    ): String {
        val file = create(target, zipName)
        var isWhole = false
        try {
            unfinished.remember(UnfinishedZip.Entry(file, zipName))
            files.openForWriting(file).use { descriptor ->
                val free = freeBytes(descriptor)
                if (free != null && free < expectedBytes) throw ZipFailedException(ZipProblem.NO_SPACE, null, null)
                val output = ParcelFileDescriptor.AutoCloseOutputStream(descriptor)
                writer.write(SyncOnClose(output), playlistFileName, playlistText, songs, onCopied)
            }
            beforeFinish()
            // Before finish: a zip that other apps can see must never be deleted as a half file.
            unfinished.forget()
            target.finish(file)
            isWhole = true
            return files.nameOf(file) ?: zipName
        } catch (e: SongUnreadableException) {
            throw ZipFailedException(ZipProblem.SONG_UNREADABLE, e.nameInZip, e)
        } catch (e: IOException) {
            throw ZipFailedException(problemOf(e), null, e)
        } catch (e: SecurityException) {
            throw ZipFailedException(ZipProblem.FOLDER_UNAVAILABLE, null, e)
        } finally {
            if (!isWhole) files.delete(file)
        }
    }

    /** Deletes the half file of an export the app's end cut off; returns the zip's name. */
    fun takeInterrupted(): String? {
        val entry = unfinished.read() ?: return null
        files.delete(entry.file)
        unfinished.forget()
        return entry.name
    }

    private fun create(target: ZipTarget, zipName: String): Uri =
        try {
            target.create(zipName)
        } catch (e: IOException) {
            throw ZipFailedException(ZipProblem.FOLDER_UNAVAILABLE, null, e)
        } catch (e: RuntimeException) {
            // SecurityException, IllegalArgumentException or IllegalStateException: the folder was
            // deleted or moved, its access was taken back, or the storage is not there.
            throw ZipFailedException(ZipProblem.FOLDER_UNAVAILABLE, null, e)
        }

    /** Writes everything to the storage before the file counts as whole. */
    private class SyncOnClose(private val output: ParcelFileDescriptor.AutoCloseOutputStream) : java.io.OutputStream() {
        override fun write(b: Int) = output.write(b)

        override fun write(b: ByteArray, off: Int, len: Int) = output.write(b, off, len)

        override fun close() {
            try {
                output.fd.sync()
            } catch (e: java.io.SyncFailedException) {
                // A place that is no real file (a cloud folder) can't sync.
            }
            output.close()
        }
    }

    companion object {
        fun problemOf(error: IOException): ZipProblem =
            when (errnoOf(error)) {
                OsConstants.ENOSPC, OsConstants.EDQUOT -> ZipProblem.NO_SPACE
                OsConstants.EFBIG -> ZipProblem.TOO_LARGE
                else -> ZipProblem.WRITE_FAILED
            }

        private fun errnoOf(error: Throwable): Int? =
            generateSequence(error) { it.cause }.filterIsInstance<ErrnoException>().firstOrNull()?.errno

        private fun freeBytesOf(descriptor: ParcelFileDescriptor): Long? =
            try {
                Os.fstatvfs(descriptor.fileDescriptor).let { it.f_bavail * it.f_frsize }
            } catch (e: ErrnoException) {
                // A cloud folder has no size; a full one fails while writing.
                null
            }
    }
}
