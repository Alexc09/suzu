package dev.musicplayer.music_player.fullbackup

import android.content.Context
import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.File
import java.io.FileOutputStream
import java.io.IOException

/**
 * The songs that restores have written, until the user's data follows or is not wanted ([forgetAll]). A restore that
 * ended early gets no other note, so without this one the next restore would take its songs for the user's own.
 *
 * One line for each song, added at the end, so thousands of songs cost no more than one line each. An app that is
 * closed at a line leaves a cut one, which fits no file. Blocking. Thread-safe.
 */
class WrittenSongsNote(context: Context, private val syncToDisk: (FileOutputStream) -> Unit = { it.fd.sync() }) {
    private val file = File(context.noBackupFilesDir, FILE)

    /** To be called before the song gets its name at [path]. Throws [IOException] when that is not on the disk. */
    fun add(path: String, sizeBytes: Long) = synchronized(ONE_AT_A_TIME) {
        // The line break in front ends a line that was cut off.
        FileOutputStream(file, true).use { it.writeSynced("\n" + lineOf(path, sizeBytes)) }
    }

    /**
     * The noted songs that are among [present], as large as they were written. Those that are not are forgotten, so the
     * note never holds more songs than the phone. Throws [IOException].
     */
    fun songsAmong(present: List<PresentFile>): WrittenSongs = synchronized(ONE_AT_A_TIME) {
        if (!file.exists()) return WrittenSongs(emptyMap())
        val sizes = present.associate { comparableFileName(it.path) to it.sizeBytes }
        val lines = file.readLines().filter { it.isNotEmpty() }
        val here = LinkedHashMap<String, PresentFile>()
        for (line in lines) {
            val sizeBytes = line.substringBefore(' ').toLongOrNull() ?: continue
            val path = line.substringAfter(' ', "")
            val key = comparableFileName(path)
            if (sizes[key] == sizeBytes) here[key] = PresentFile(path, sizeBytes)
        }
        if (here.size < lines.size) rewrite(here.values)
        WrittenSongs(here.mapValues { it.value.sizeBytes })
    }

    private fun rewrite(songs: Collection<PresentFile>) {
        val new = File(file.path + ".new")
        FileOutputStream(new).use { output -> output.writeSynced(songs.joinToString("") { lineOf(it.path, it.sizeBytes) }) }
        if (!new.renameTo(file)) throw IOException("The note of the written songs could not be replaced")
    }

    /** Throws [IOException] when the note is still there. */
    fun forgetAll() = synchronized(ONE_AT_A_TIME) {
        if (!file.delete() && file.exists()) throw IOException("The note of the written songs could not be deleted")
    }

    private fun lineOf(path: String, sizeBytes: Long) = "$sizeBytes $path\n"

    private fun FileOutputStream.writeSynced(text: String) {
        write(text.toByteArray())
        syncToDisk(this)
    }

    private companion object {
        const val FILE = "written-restored-songs"
        val ONE_AT_A_TIME = Any()
    }
}

/** From [WrittenSongsNote.songsAmong]. */
class WrittenSongs(private val sizeByPath: Map<String, Long>) {
    fun has(path: String): Boolean = comparableFileName(path) in sizeByPath
}
