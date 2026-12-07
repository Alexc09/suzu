package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import java.io.File
import java.io.FileOutputStream
import java.io.IOException

/** What [SafeSongWrite] did with a song. */
sealed interface SongWriteResult {
    /** The song holds the new bytes, checked. */
    data object Saved : SongWriteResult

    /** The caller made no new file, so the song was not touched. */
    data object NotMade : SongWriteResult

    data object ReadFailed : SongWriteResult

    /** Android did not let the app write; the song was not touched. */
    data object AccessDenied : SongWriteResult

    /** Nothing written, or the old bytes are back, checked. */
    data object LeftAsItWas : SongWriteResult

    /** The song is broken. Its old file is at [rescuedPath]; null: kept here, and offered again. */
    data class Broken(val rescuedPath: String?) : SongWriteResult

    /** An earlier write of this song was cut off, and the song is not put back yet. */
    data object BrokenEarlier : SongWriteResult
}

/**
 * Writes new bytes over a song in place (same media store id) without ever losing it, also when
 * the app is killed half-way. Before the song is touched, a whole copy of it and a note are on the
 * disk ([SongWriteNotes]); they go only once the song is known to be whole. [findBroken] settles the
 * notes of an earlier run. Blocking; one song at a time in the whole process.
 */
class SafeSongWrite(
    private val files: SongFileStore,
    private val notes: SongWriteNotes,
    private val rescued: RescuedSongs,
) {
    /**
     * Gives [makeNew] a copy of the song and writes the file it returns over the song. [makeNew]
     * must leave the copy as it is; it returns null to leave the song alone. [users] are off the
     * song's file only while it is written over and checked.
     */
    fun write(
        song: SongFileInfo,
        users: SongFileUsers = SongFileUsers.None,
        makeNew: (original: File) -> File?,
    ): SongWriteResult = synchronized(oneAtATime) {
        notes.read(song.mediaStoreId)?.let { if (isBroken(it)) return SongWriteResult.BrokenEarlier }
        val original = notes.originalFile(song.mediaStoreId, song.displayName.substringAfterLast('.', "").lowercase())
        try {
            val originalSum = copy(song, original) ?: return SongWriteResult.ReadFailed
            val new = makeNew(original) ?: return SongWriteResult.NotMade
            val note: SongWriteNote
            try {
                val newSum = FileSum.of(new.inputStream())
                note = SongWriteNote(song.mediaStoreId, song.displayName, song.dataPath, originalSum, newSum)
                notes.write(note)
            } catch (e: IOException) {
                return SongWriteResult.LeftAsItWas
            }
            return users.whileOff(song.mediaStoreId) { replace(song, note, original, new) }
        } finally {
            if (notes.read(song.mediaStoreId) == null) original.delete()
        }
    }

    /**
     * The songs an earlier write left broken. A song that holds its old or its new bytes is fine:
     * its copy and note are deleted.
     */
    fun findBroken(): List<SongWriteNote> = synchronized(oneAtATime) {
        notes.deleteLeftovers()
        // A song on a card that is not in the phone can't be looked at: its copy waits for the card.
        notes.all().filter { isBroken(it) && files.isStorageWritable(songAsNoted(it)) }
    }

    /** The song of a broken write as the media store has it now; null when its file is gone. */
    fun songToPutBack(mediaStoreId: Long): SongFileInfo? = notes.read(mediaStoreId)?.let(::songOf)

    /** Writes the old bytes back. The copy stays unless the song is whole or the copy is rescued. */
    fun putBack(mediaStoreId: Long): SongWriteResult = synchronized(oneAtATime) {
        val note = notes.read(mediaStoreId) ?: return SongWriteResult.LeftAsItWas
        if (!isBroken(note)) return SongWriteResult.LeftAsItWas
        val original = notes.originalOf(note)
        val song = songOf(note) ?: return rescue(note, original)
        try {
            files.overwrite(song, original)
        } catch (e: SecurityException) {
            return SongWriteResult.AccessDenied
        } catch (e: IOException) {
            // The check below finds the song still broken.
        }
        if (!isBroken(note)) return SongWriteResult.LeftAsItWas
        return rescue(note, original)
    }

    private fun replace(song: SongFileInfo, note: SongWriteNote, original: File, new: File): SongWriteResult {
        var isDenied = false
        try {
            files.overwrite(song, new)
        } catch (e: SecurityException) {
            isDenied = true
        } catch (e: IOException) {
            // The check below tells what the song holds.
        }
        when (sumOf(song)) {
            note.new -> {
                notes.delete(note)
                return SongWriteResult.Saved
            }
            note.original -> {
                notes.delete(note)
                return if (isDenied) SongWriteResult.AccessDenied else SongWriteResult.LeftAsItWas
            }
            else -> Unit
        }
        try {
            files.overwrite(song, original)
        } catch (e: SecurityException) {
            // As below.
        } catch (e: IOException) {
            // The check below finds the song still broken.
        }
        if (sumOf(song) == note.original) {
            notes.delete(note)
            return SongWriteResult.LeftAsItWas
        }
        return rescue(note, original)
    }

    private fun rescue(note: SongWriteNote, original: File): SongWriteResult {
        val path = rescued.save(original, note.displayName, note.original)
        if (path != null) notes.delete(note)
        return SongWriteResult.Broken(path)
    }

    /** Deletes the note and the copy when the song is whole. */
    private fun isBroken(note: SongWriteNote): Boolean {
        val sum = songOf(note)?.let(::sumOf)
        if (sum == null || (sum != note.original && sum != note.new)) return true
        notes.delete(note)
        return false
    }

    /** Never another file that got the song's id, or the song under a new id. */
    private fun songOf(note: SongWriteNote): SongFileInfo? =
        files.find(note.mediaStoreId)?.takeIf { it.dataPath == note.dataPath } ?: files.findByPath(note.dataPath)

    private fun songAsNoted(note: SongWriteNote) =
        SongFileInfo(note.mediaStoreId, note.displayName, note.dataPath, note.original.sizeBytes)

    private fun copy(song: SongFileInfo, target: File): FileSum? =
        try {
            FileOutputStream(target).use { out -> FileSum.of(files.open(song), out).also { out.fd.sync() } }
        } catch (e: IOException) {
            null
        } catch (e: SecurityException) {
            null
        }

    private fun sumOf(song: SongFileInfo): FileSum? =
        try {
            FileSum.of(files.open(song))
        } catch (e: IOException) {
            null
        } catch (e: SecurityException) {
            null
        }

    private companion object {
        // Also across a screen that closed and opened again: the trim and the tag editor of the old
        // one may still write, and their copies are not leftovers.
        val oneAtATime = Any()
    }
}
