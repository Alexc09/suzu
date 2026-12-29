package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import android.system.Os
import android.util.Log
import androidx.annotation.RequiresApi
import dev.musicplayer.music_player.songfile.SongFileFailedException
import dev.musicplayer.music_player.songfile.SongFileProblem
import dev.musicplayer.music_player.songfile.SongFileRoom
import java.io.File
import java.io.FileDescriptor
import java.io.IOException
import java.io.InputStream
import java.nio.channels.SeekableByteChannel
import java.util.concurrent.CancellationException

/** Where a song of the backup is now. */
sealed interface SongOutcome {
    /** On this phone, at [path]. [isNew]: this restore put it there, or an earlier one whose playlists never came. */
    data class Here(val path: String, val isNew: Boolean) : SongOutcome

    /** Not put back. It is still in the zip. [fileInTheWay]: for [SongProblem.IN_THE_WAY], the file that stays. */
    data class Missing(val problem: SongProblem, val fileInTheWay: String? = null) : SongOutcome
}

data class RestoredSong(val song: ListedSong, val outcome: SongOutcome)

/** Why a restore ended before its last song. */
sealed interface RestoreStop {
    data object Asked : RestoreStop

    data class NoRoom(val neededBytes: Long, val freeBytes: Long?) : RestoreStop

    /** The picked file can't be read any more: a card taken out, or the access has ended. */
    data class ZipGone(val reason: String) : RestoreStop

    /** [reason] is for the log. */
    data class Failed(val reason: String) : RestoreStop
}

/**
 * [songs]: every song in the zip, in the order of its list; empty only when the zip or the phone's list of files could
 * not be read at all. [stop] is null when the restore got to the last song. [neverInBackup]: songs of the phone that
 * made the backup, but not in the zip.
 */
data class SongRestoreEnd(val songs: List<RestoredSong>, val stop: RestoreStop?, val neverInBackup: List<PlacedSong> = emptyList())

/** The songs to add, how many of them are done, and the same in bytes. */
data class SongRestoreProgress(val songsDone: Int, val songCount: Int, val copiedBytes: Long, val totalBytes: Long)

/**
 * Puts the songs of a full backup back on the phone, one after another. Each one gets its name only when it is whole
 * and compared with its checksum. No file that is here is opened, changed or deleted. Ending at any point leaves whole
 * songs, and a second restore goes on from there. Each new song gets its lyrics file right after it, and at the end so do
 * all other songs that are here, where none is: they change nothing in what is told of the songs. Blocking.
 */
@RequiresApi(Build.VERSION_CODES.Q)
class SongRestorer(
    private val limits: RestoreLimits,
    private val notes: SongRestoreNotes,
    private val writtenSongs: WrittenSongsNote,
    private val target: RestoredSongTarget,
    private val room: SongFileRoom,
    private val openZip: (Uri) -> SeekableByteChannel,
    private val filesOnPhone: () -> List<PresentFile>,
    private val placementOf: (List<PresentFile>) -> MusicPlacement = FullBackupOpener::placementOnThisPhone,
    private val syncToDisk: (FileDescriptor) -> Unit = Os::fsync,
    private val androidVersion: Int = Build.VERSION.SDK_INT,
    hasFile: (path: String) -> Boolean = { File(it).exists() },
) {
    private val lyricsRestorer = LyricsRestorer(notes, target, room, syncToDisk, hasFile)

    constructor(context: Context, limits: RestoreLimits) : this(
        limits,
        SongRestoreNotes(context),
        WrittenSongsNote(context),
        RestoredSongTarget(context.contentResolver, context.packageName),
        SongFileRoom(context.filesDir),
        { OpenBackupZip.channelOf(context.contentResolver, it) },
        PhoneSongFiles(context.contentResolver)::read,
    )

    /** An error of the picked zip's storage, told apart from one of the phone's. */
    private class ZipGoneException(cause: IOException) : IOException(cause)

    /**
     * [isStopped] is asked before each song, after each buffer and before a song gets its name. [onProgress] comes very
     * often. Does not throw for ordinary failures.
     */
    fun restore(picked: Uri, isStopped: () -> Boolean, onProgress: (SongRestoreProgress) -> Unit): SongRestoreEnd {
        SongRestoreCleanup(notes, target).cleanUp()
        val channel = try {
            openZip(picked)
        } catch (e: IOException) {
            return SongRestoreEnd(emptyList(), RestoreStop.ZipGone(e.toString()))
        }
        return channel.use {
            val zip: OpenBackupZip
            val list: MusicList
            val songs = try {
                zip = OpenBackupZip(channel, limits)
                list = zip.readMusicList() ?: throw damagedZip("No list of songs")
                zip.songsOf(list)
            } catch (e: IOException) {
                return SongRestoreEnd(emptyList(), RestoreStop.ZipGone(e.toString()))
            }
            val present: List<PresentFile>
            val written: WrittenSongs
            try {
                present = filesOnPhone()
                written = writtenSongs.songsAmong(present)
            } catch (e: IOException) {
                return SongRestoreEnd(emptyList(), RestoreStop.Failed(e.toString()))
            }
            val placement = placementOf(present)
            Run(zip, songs, placement, written, isStopped, onProgress).run().copy(neverInBackup = neverInBackup(list, placement))
        }
    }

    /** Named with the file at their old path, if there is one: that is the song itself then, on the same phone. */
    private fun neverInBackup(list: MusicList, placement: MusicPlacement): List<PlacedSong> {
        val paths = list.leftOut.map { it.path }
        return paths.zip(placement.filesAt(paths, list.songs)) { path, file ->
            PlacedSong(path, SongOutcome.Missing(SongProblem.NEVER_IN_BACKUP, file))
        }
    }

    private inner class Run(
        private val zip: OpenBackupZip,
        private val songs: List<SongInZip>,
        private val placement: MusicPlacement,
        private val written: WrittenSongs,
        private val isStopped: () -> Boolean,
        private val onProgress: (SongRestoreProgress) -> Unit,
    ) {
        private val good = songs.filter { it.problem == null }
        private val places = placement.place(good.map { it.song })
        private val outcomes = places.map(::outcomeAtOnce).toTypedArray()
        private val totalBytes = good.indices.filter { places[it] is SongPlace.Add }.sumOf { good[it].song.sizeBytes }
        private val songCount = places.count { it is SongPlace.Add }
        private var songsDone = 0
        private var copiedBytes = 0L
        private val buffer = ByteArray(BUFFER_BYTES)

        /** Null for a song that has to be written, or waits for its twin. */
        private fun outcomeAtOnce(place: SongPlace): SongOutcome? = when (place) {
            is SongPlace.HereAlready -> SongOutcome.Here(place.path, isNew = written.has(place.path))
            is SongPlace.InTheWay -> SongOutcome.Missing(SongProblem.IN_THE_WAY, place.path)
            is SongPlace.Add, is SongPlace.Twin -> null
        }

        fun run(): SongRestoreEnd {
            val stop = writeAll()
            places.forEachIndexed { index, place ->
                val twin = (place as? SongPlace.Twin)?.let { outcomes[it.first] }
                if (outcomes[index] == null) outcomes[index] = twin
            }
            val here = placement.findHere(songs.filter { it.problem != null }.map { it.song }, good.map { it.song }).iterator()
            var next = 0
            val restored = songs.map { song ->
                val outcome = song.problem?.let { problem ->
                    here.next()?.let { SongOutcome.Here(it, isNew = written.has(it)) } ?: SongOutcome.Missing(problem)
                } ?: outcomes[next++]
                RestoredSong(song.song, outcome ?: SongOutcome.Missing(SongProblem.NOT_REACHED))
            }
            return SongRestoreEnd(restored, stop ?: addLyrics(restored))
        }

        /** Returns [RestoreStop.Asked] or null: the songs are all done, so nothing else counts as an early end. */
        private fun addLyrics(restored: List<RestoredSong>): RestoreStop? {
            // Android 10 hides the lyrics files of other apps, and does not let the app read them.
            if (androidVersion < Build.VERSION_CODES.R) return null
            var notAdded = 0
            for ((song, outcome) in restored) {
                if (song.lyrics == null || outcome !is SongOutcome.Here) continue
                if (isStopped()) return RestoreStop.Asked
                when (addLyrics(song, outcome.path)) {
                    LyricsOutcome.THERE -> Unit
                    LyricsOutcome.NOT_ADDED -> notAdded++
                    LyricsOutcome.NO_MORE -> break
                }
            }
            if (notAdded > 0) Log.i(TAG, "Lyrics files that could not be added: $notAdded")
            return null
        }

        private fun addLyrics(song: ListedSong, path: String): LyricsOutcome = try {
            if (lyricsRestorer.add(path) { fromZip { zip.lyricsOf(song) } }) LyricsOutcome.THERE else LyricsOutcome.NOT_ADDED
        } catch (e: ZipGoneException) {
            LyricsOutcome.NO_MORE
        } catch (e: SongFileFailedException) {
            LyricsOutcome.NO_MORE
        } catch (e: IOException) {
            if (SongFileProblem.of(e) == SongFileProblem.NO_SPACE) LyricsOutcome.NO_MORE else LyricsOutcome.NOT_ADDED
        } catch (e: RuntimeException) {
            // What the media store throws for a folder or type that it doesn't take.
            LyricsOutcome.NOT_ADDED
        }

        /** Before the song counts as done, so that the progress never stands still at the end. The end tries again. */
        private fun addLyricsOfNew(index: Int) {
            val song = good[index].song
            val outcome = outcomes[index]
            if (androidVersion < Build.VERSION_CODES.R || song.lyrics == null || outcome !is SongOutcome.Here) return
            addLyrics(song, outcome.path)
        }

        /** Null after the last song. */
        private fun writeAll(): RestoreStop? {
            for ((index, place) in places.withIndex()) {
                if (place !is SongPlace.Add) continue
                write(index, place)?.let { return it }
                addLyricsOfNew(index)
                songsDone++
                tellProgress()
            }
            for ((index, place) in places.withIndex()) {
                if (place !is SongPlace.Twin) continue
                val first = outcomes[place.first]
                // The first one's bytes were bad, or Android refused them once: these are worth a try.
                val isLost = first is SongOutcome.Missing && first.problem in setOf(SongProblem.DAMAGED, SongProblem.WRITE_FAILED)
                if (outcomes[index] != null || !isLost) continue
                write(index, place.add)?.let { return it }
                // For more twins of the same song.
                if (outcomes[index] is SongOutcome.Here) outcomes[place.first] = outcomes[index]
            }
            return null
        }

        /** Notes the outcome of one song; returns why the whole restore has to end, or null. */
        private fun write(index: Int, place: SongPlace.Add): RestoreStop? {
            val entry = good[index].entry!!
            try {
                stopIfAsked()
                val check = room.checkOnPhone(entry.sizeBytes)
                if (check.problem != null) return RestoreStop.NoRoom(check.neededBytes, check.freeBytes)
                outcomes[index] = fromZip { zip.problemOfContent(entry) }?.let { SongOutcome.Missing(it) } ?: writeFile(entry, place)
            } catch (e: CancellationException) {
                return RestoreStop.Asked
            } catch (e: ZipGoneException) {
                return RestoreStop.ZipGone(e.toString())
            } catch (e: UnreadableZipException) {
                outcomes[index] = SongOutcome.Missing(SongProblem.DAMAGED)
            } catch (e: IOException) {
                if (SongFileProblem.of(e) == SongFileProblem.NO_SPACE) {
                    return room.checkOnPhone(entry.sizeBytes).let { RestoreStop.NoRoom(it.neededBytes, it.freeBytes) }
                }
                outcomes[index] = SongOutcome.Missing(SongProblem.WRITE_FAILED)
            } catch (e: RuntimeException) {
                // What the media store throws for a folder or type that it doesn't take.
                outcomes[index] = SongOutcome.Missing(SongProblem.WRITE_FAILED)
            }
            return null
        }

        private fun writeFile(entry: ZipDirectoryEntry, place: SongPlace.Add): SongOutcome {
            val temporaryName = notes.begin(place.fileName)
            var isNamed = false
            try {
                val file = target.create(place, temporaryName)
                copy(entry, file)
                stopIfAsked()
                writtenSongs.add(place.path, entry.sizeBytes)
                val path = target.publish(file, place)
                isNamed = true
                if (path != null && path != place.path) noteOtherName(path, entry.sizeBytes)
                return if (path == null) SongOutcome.Missing(SongProblem.IN_THE_WAY, place.path) else SongOutcome.Here(path, isNew = true)
            } finally {
                notes.end(temporaryName, isNamed, target)
            }
        }

        /** The song is whole and has its name, so a failure here must not count as one of the song. */
        private fun noteOtherName(path: String, sizeBytes: Long) {
            try {
                writtenSongs.add(path, sizeBytes)
            } catch (e: IOException) {
                // Only a restore that is cut off after this one takes the song for the user's own.
            }
        }

        /** Returns only when the file has every byte, they fit the checksum, and they are on the disk. */
        private fun copy(entry: ZipDirectoryEntry, file: Uri) {
            val descriptor = target.open(file)
            ParcelFileDescriptor.AutoCloseOutputStream(descriptor).use { output ->
                fromZip { zip.open(entry) }.use { input ->
                    while (true) {
                        val count = fromZip { input.read(buffer) }
                        if (count < 0) break
                        output.write(buffer, 0, count)
                        copiedBytes += count
                        stopIfAsked()
                        tellProgress()
                    }
                }
                try {
                    syncToDisk(output.fd)
                } catch (e: ErrnoException) {
                    throw IOException("The song did not get to the disk", e)
                }
                if (descriptor.statSize != entry.sizeBytes) throw IOException("The new file has ${descriptor.statSize} bytes")
            }
        }

        private fun <T> fromZip(read: () -> T): T =
            try {
                read()
            } catch (e: UnreadableZipException) {
                throw e
            } catch (e: IOException) {
                throw ZipGoneException(e)
            }

        private fun tellProgress() = onProgress(SongRestoreProgress(songsDone, songCount, copiedBytes, totalBytes))

        private fun stopIfAsked() {
            if (isStopped()) throw CancellationException("The restore was stopped")
        }
    }

    /** [NO_MORE]: the next one would fail as well, as the phone is full or the zip is gone. */
    private enum class LyricsOutcome { THERE, NOT_ADDED, NO_MORE }

    private companion object {
        const val TAG = "SongRestorer"
        const val BUFFER_BYTES = 256 * 1024
    }
}
