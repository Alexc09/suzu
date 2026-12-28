package dev.musicplayer.music_player.songwrite

import android.content.Context
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest

/** A file's size and SHA-256, to tell whether a song holds the old or the new bytes. */
data class FileSum(val sizeBytes: Long, val sha256: String) {
    companion object {
        /** Reads [input] to its end and closes it, copying it into [copy] when given. */
        fun of(input: InputStream, copy: OutputStream? = null): FileSum {
            val digest = MessageDigest.getInstance("SHA-256")
            val buffer = ByteArray(BUFFER_BYTES)
            var size = 0L
            input.use {
                while (true) {
                    val count = it.read(buffer)
                    if (count < 0) break
                    digest.update(buffer, 0, count)
                    copy?.write(buffer, 0, count)
                    size += count
                }
            }
            return FileSum(size, digest.digest().joinToString("") { "%02x".format(it) })
        }

        private const val BUFFER_BYTES = 128 * 1024
    }
}

/** A song that is being written: where it is, and what it held before and will hold after. */
data class SongWriteNote(
    val mediaStoreId: Long,
    val displayName: String,
    /** The file's full path: its folder and name, so another file that got its id is not taken for it. */
    val dataPath: String,
    val original: FileSum,
    val new: FileSum,
)

/**
 * The folder with a whole copy of each song that is being written, and a note about the write.
 * It lies in `noBackupFilesDir`, which Android never empties. A copy without a readable note
 * belongs to a song whose bytes were not touched yet: the note is on the disk before they are.
 */
class SongWriteNotes(private val dir: File) {
    /** Where the copy of the song goes; it keeps its [extension], which TagLib and the cutters read. */
    fun originalFile(mediaStoreId: Long, extension: String): File {
        dir.mkdirs()
        return File(dir, "$mediaStoreId.$ORIGINAL.$extension")
    }

    fun originalOf(note: SongWriteNote): File =
        originalFile(note.mediaStoreId, extensionOf(note.displayName))

    /** Where the new file stays while it is written over the song: it tells what a cut-off write left. */
    fun newFile(mediaStoreId: Long, extension: String): File = File(dir, "$mediaStoreId.$NEW.$extension")

    fun newOf(note: SongWriteNote): File = newFile(note.mediaStoreId, extensionOf(note.displayName))

    /** Where a file that took the song's place is copied to on its way to the rescued songs. */
    fun presentFile(note: SongWriteNote): File =
        File(dir, "${note.mediaStoreId}.$PRESENT.${extensionOf(note.displayName)}")

    /** Waits for the disk: the song's bytes may be touched right after. Throws IOException. */
    fun write(note: SongWriteNote) {
        FileOutputStream(noteFile(note.mediaStoreId)).use { file ->
            val out = DataOutputStream(file)
            out.writeLong(note.mediaStoreId)
            out.writeUTF(note.displayName)
            out.writeUTF(note.dataPath)
            for (sum in listOf(note.original, note.new)) {
                out.writeLong(sum.sizeBytes)
                out.writeUTF(sum.sha256)
            }
            out.flush()
            file.fd.sync()
        }
    }

    fun read(mediaStoreId: Long): SongWriteNote? =
        try {
            DataInputStream(noteFile(mediaStoreId).inputStream().buffered()).use {
                SongWriteNote(it.readLong(), it.readUTF(), it.readUTF(), readSum(it), readSum(it))
            }
        } catch (e: IOException) {
            // No note, or one cut off before it was whole: the song was not touched.
            null
        }

    fun all(): List<SongWriteNote> =
        dir.listFiles().orEmpty().filter { it.name.endsWith(NOTE_END) }
            .mapNotNull { it.name.removeSuffix(NOTE_END).toLongOrNull() }.sorted().mapNotNull(::read)

    /** The note goes first: copies left without one is deleted by [deleteLeftovers]. */
    fun delete(note: SongWriteNote) {
        noteFile(note.mediaStoreId).delete()
        originalOf(note).delete()
        newOf(note).delete()
    }

    /** Deletes copies and half notes of songs that were never touched. Not while a song is written. */
    fun deleteLeftovers() {
        val kept = all().flatMap { listOf(noteFile(it.mediaStoreId), originalOf(it), newOf(it)) }.toSet()
        dir.listFiles().orEmpty().filterNot { it in kept }.forEach { it.delete() }
    }

    private fun readSum(input: DataInputStream) = FileSum(input.readLong(), input.readUTF())

    private fun extensionOf(displayName: String) = displayName.substringAfterLast('.', "").lowercase()

    private fun noteFile(mediaStoreId: Long) = File(dir, "$mediaStoreId$NOTE_END")

    companion object {
        private const val FOLDER = "song-writes"

        /** The ones of the app. */
        fun of(context: Context) = SongWriteNotes(File(context.noBackupFilesDir, FOLDER))

        private const val ORIGINAL = "original"
        private const val NEW = "new"
        private const val PRESENT = "present"
        private const val NOTE_END = ".note"
    }
}
