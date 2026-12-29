package dev.musicplayer.music_player.system

import android.content.ContentResolver
import android.net.Uri
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream

/** A picked file could not be read, or there is no room for its copy. */
class PickedFileUnreadableException(message: String, cause: Throwable) : Exception(message, cause)

/**
 * Copies of files the user picked in Android's file picker or in the backup folder, for Flutter, which
 * can't read a content address itself and deletes each copy after reading it. Blocking: call it off the main thread.
 */
class PickedFileCopies(private val resolver: ContentResolver, private val cacheDir: File) {
    private val folder = File(cacheDir, "picked-file")

    /** The copy of [uri], or null when it holds more than [maxBytes]. Any copy that is not whole is deleted. */
    fun copy(uri: Uri, maxBytes: Long): File? {
        var unfinished: File? = null
        try {
            folder.makeOwnFolder()
            val copy = File.createTempFile("copy", null, folder).also { unfinished = it }
            val input = resolver.openInputStream(uri) ?: throw FileNotFoundException("Can't open the picked file")
            if (!input.use { copyAtMost(it, copy, maxBytes) }) return null
            unfinished = null
            return copy
        } catch (e: IOException) {
            throw PickedFileUnreadableException("Could not read the picked file: ${e.message}", e)
        } catch (e: RuntimeException) {
            // The other app's provider can fail in any way it likes.
            throw PickedFileUnreadableException("Could not read the picked file: ${e.message}", e)
        } finally {
            unfinished?.delete()
        }
    }

    /** False as soon as [input] has more than [maxBytes], which are never written. */
    private fun copyAtMost(input: InputStream, copy: File, maxBytes: Long): Boolean =
        copy.outputStream().use { output ->
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            var copiedBytes = 0L
            var count = input.read(buffer)
            while (count >= 0 && copiedBytes + count <= maxBytes) {
                output.write(buffer, 0, count)
                copiedBytes += count
                count = input.read(buffer)
            }
            count < 0
        }

    /**
     * For the app's start: copies left when the app was closed while it read one, and the folder of the
     * file_picker package, where versions up to 1.3.0 left a whole copy of every picked file.
     */
    fun deleteLeftovers() {
        folder.deleteRecursively()
        File(cacheDir, "file_picker").deleteRecursively()
    }
}
