package dev.musicplayer.music_player.songfile

import android.content.ContentResolver
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.io.FileDescriptor
import java.io.FileNotFoundException
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.CancellationException

/** [mediaStoreId] is null for a file in a picked folder. */
data class SavedSongFile(val file: Uri, val fileName: String, val bytes: Long, val mediaStoreId: Long?)

/**
 * Copies a whole song file from the app's own folder to where it goes, so that a whole file or none
 * is there afterwards, and no other file is ever written over. Blocking.
 */
class SongFilePublisher(
    private val resolver: ContentResolver,
    private val unfinished: UnfinishedSongFiles,
    private val targetOf: (Uri?) -> SongFileTarget?,
    private val freeBytesOf: (ParcelFileDescriptor) -> Long? = SongFileRoom::freeBytesOf,
    private val syncToDisk: (FileDescriptor) -> Unit = Os::fsync,
) {
    /**
     * Saves the app's own copy of [note] under the name and in the folder of [note], then forgets
     * the note and that copy. When it fails, both stay, so another try (also with another name or
     * folder in the note) only copies; [UnfinishedSongFiles.forget] ends it.
     *
     * [onCopied] and [beforePublish] may throw [CancellationException] to stop, which comes out of
     * here after the half file is deleted. After [beforePublish] the file counts as saved.
     */
    fun save(
        note: UnfinishedSongFile,
        beforePublish: () -> Unit = {},
        onCopied: (Long) -> Unit = {},
    ): SavedSongFile {
        val target = targetOf(note.treeUri)
        if (target == null) {
            markTold(note)
            throw failed(SongFileProblem.FOLDER_UNAVAILABLE, "This Android needs a picked folder")
        }
        return try {
            copyAndPublish(target, note, beforePublish, onCopied)
        } catch (e: SongFileFailedException) {
            throw e
        } catch (e: CancellationException) {
            throw e
        } catch (e: IOException) {
            throw failed(problemOf(e, target), "The song file was not written", e)
        } catch (e: RuntimeException) {
            // What the media store and folder apps throw when the storage or the access is gone.
            throw failed(problemOf(IOException(e), target), "The song file was not written", e)
        }
    }

    private fun copyAndPublish(
        target: SongFileTarget,
        note: UnfinishedSongFile,
        beforePublish: () -> Unit,
        onCopied: (Long) -> Unit,
    ): SavedSongFile {
        val source = unfinished.privateFile(note)
        var copy = note
        var file: Uri? = null
        var isSaved = false
        try {
            refuseTakenName(target, note.fileName)
            copy = unfinished.beginCopy(note)
            file = target.create(copy.temporaryName)
            write(source, file, onCopied)
            beforePublish()
            // Copying takes a while: another app may have made a file of that name by now.
            refuseTakenName(target, copy.fileName)
            unfinished.write(copy.copy(isPublishing = true))
            file = publish(target, file, copy.fileName)
            isSaved = true
        } finally {
            if (!isSaved) removeHalfFile(target, file, copy)
        }
        val savedBytes = source.length()
        unfinished.forget(copy)
        return SavedSongFile(file, copy.fileName, savedBytes, mediaStoreIdOf(file))
    }

    private fun write(source: File, file: Uri, onCopied: (Long) -> Unit) {
        val descriptor = resolver.openFileDescriptor(file, "w")
            ?: throw FileNotFoundException("Can't open the new song file for writing")
        ParcelFileDescriptor.AutoCloseOutputStream(descriptor).use { output ->
            val expectedBytes = source.length()
            val freeBytes = freeBytesOf(descriptor)
            if (freeBytes != null && freeBytes < expectedBytes) {
                throw failed(SongFileProblem.NO_SPACE, "$freeBytes bytes free of $expectedBytes")
            }
            val copiedBytes = source.inputStream().use { input ->
                val buffer = ByteArray(BUFFER_BYTES)
                var copied = 0L
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    output.write(buffer, 0, count)
                    copied += count
                    onCopied(copied)
                }
                copied
            }
            if (copiedBytes != expectedBytes) throw IOException("Copied $copiedBytes bytes of $expectedBytes")
            sync(output)
        }
    }

    /** The bytes are on the disk before the file counts as whole. */
    private fun sync(output: FileOutputStream) {
        try {
            syncToDisk(output.fd)
        } catch (e: ErrnoException) {
            // A folder app that gives no real file (a cloud folder) can't sync; it saves by itself.
            if (e.errno != OsConstants.EINVAL && e.errno != OsConstants.ENOSYS) {
                throw IOException("The song file did not get to the disk", e)
            }
        }
    }

    /** Android gives another name when one is taken by a file that this app may not see. */
    private fun publish(target: SongFileTarget, file: Uri, fileName: String): Uri {
        val published = try {
            target.publish(file, fileName)
        } catch (e: Exception) {
            // Deleted first: it may have its name already, and must not count as the file in the way.
            target.delete(file)
            refuseTakenName(target, fileName)
            throw e
        }
        // A whole file whose name can't be read has the name it was given, as far as anyone knows.
        val nameGiven = target.nameOf(published) ?: return published
        if (isSameFileName(nameGiven, fileName)) return published
        target.delete(published)
        val problem = if (isNumbered(nameGiven, fileName)) SongFileProblem.NAME_TAKEN else SongFileProblem.WRITE_FAILED
        throw failed(problem, "Android gave the song file another name")
    }

    /** "Song (1).mp3" for "Song.mp3". */
    private fun isNumbered(nameGiven: String, fileName: String): Boolean {
        val ending = "." + fileName.substringAfterLast('.')
        val start = fileName.removeSuffix(ending)
        return nameGiven.startsWith(start) && NUMBER.matches(nameGiven.removePrefix(start).removeSuffix(ending))
    }

    private fun refuseTakenName(target: SongFileTarget, fileName: String) {
        if (target.names().any { isSameFileName(it, fileName) }) {
            throw failed(SongFileProblem.NAME_TAKEN, "A file of that name is in the folder")
        }
    }

    private fun removeHalfFile(target: SongFileTarget, file: Uri?, note: UnfinishedSongFile) {
        val isDeleted = file != null && target.delete(file)
        val isLeft = !isDeleted && target.removeHalfFile(note.temporaryName) == HalfFile.UNREACHABLE
        try {
            if (isLeft) unfinished.leaveForNextStart(note)
        } catch (e: IOException) {
            // A full storage: the note from before the copy is still there and holds the same file.
            return
        }
        markTold(note)
    }

    /** The user sees how this save ended, so the next start says nothing about it. */
    private fun markTold(note: UnfinishedSongFile) {
        try {
            unfinished.write(note.copy(isTold = true))
        } catch (e: IOException) {
            // A full storage: the next start says once more that the file was not saved.
        }
    }

    private fun problemOf(error: IOException, target: SongFileTarget): SongFileProblem {
        val problem = SongFileProblem.of(error)
        val isFolderGone = problem == SongFileProblem.WRITE_FAILED && !target.isAvailable()
        return if (isFolderGone) SongFileProblem.FOLDER_UNAVAILABLE else problem
    }

    private fun mediaStoreIdOf(file: Uri): Long? =
        if (file.authority == MediaStore.AUTHORITY) file.lastPathSegment?.toLongOrNull() else null

    private fun failed(problem: SongFileProblem, message: String, cause: Throwable? = null) =
        SongFileFailedException(problem, message, cause)

    private companion object {
        const val BUFFER_BYTES = 256 * 1024
        val NUMBER = Regex(""" ?\(\d+\)""")
    }
}
