package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import dev.musicplayer.music_player.songfile.SongFileRoom
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.nio.channels.SeekableByteChannel
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/** What a picked file is. */
sealed interface PickedBackup {
    /** A backup without songs. Read it as always. */
    data object Small : PickedBackup

    /**
     * A backup with songs. [smallZip] has the app's own files and belongs to the caller, who deletes it. [damagedFiles]:
     * the ones of them that can't be read, or are too large; `backup.json` never is. [leftOut]: songs that this backup
     * never had.
     */
    data class Full(val smallZip: File, val damagedFiles: Set<String>, val leftOut: List<LeftOutSong>, val counts: RestoreCounts) : PickedBackup

    /** Cut off or broken, or larger than any real backup. */
    data object Damaged : PickedBackup

    data object NoBackup : PickedBackup

    /** Its songs are listed in a way that this version doesn't know. */
    data object NewerVersion : PickedBackup

    /** A cloud app gives the file only from front to back. A small backup can still be read that way. */
    data object NotSeekable : PickedBackup
}

/** What a restore would do with the songs now. The first five are all songs in the zip together. */
data class RestoreCounts(
    val toAdd: Int,
    val hereAlready: Int,
    val inTheWay: Int,
    /** Twice in the backup, byte for byte, for one place: written once. */
    val twins: Int,
    /** Damaged, no songs, or not for this version, and not on the phone either. */
    val notRestorable: Int,
    /** Of [toAdd]: Android doesn't let the app write to their own folder. */
    val toOtherFolder: Int,
    /** Of the songs to add alone. */
    val songBytes: Long,
    /** With some spare room, and room for lyrics files when the phone has that too: they never keep the songs away. */
    val neededBytes: Long,
    /** Null when the phone doesn't say. */
    val freeBytes: Long?,
) {
    val hasRoom: Boolean get() = songBytes == 0L || freeBytes == null || freeBytes >= neededBytes
}

/** Looks into a picked backup and at the phone, and changes nothing. Blocking: it looks at the start of every new song. */
class FullBackupOpener(
    private val limits: RestoreLimits,
    private val notes: SongRestoreNotes,
    private val room: SongFileRoom,
    private val openZip: (Uri) -> SeekableByteChannel,
    private val filesOnPhone: () -> List<PresentFile>,
    private val placementOf: (List<PresentFile>) -> MusicPlacement = ::placementOnThisPhone,
) {
    constructor(context: Context, limits: RestoreLimits) : this(context.contentResolver, context, limits)

    private constructor(resolver: ContentResolver, context: Context, limits: RestoreLimits) : this(
        limits,
        SongRestoreNotes(context),
        SongFileRoom(context.filesDir),
        { OpenBackupZip.channelOf(resolver, it) },
        PhoneSongFiles(resolver)::read,
    )

    /** Throws [IOException] when the file, the phone's list of files or the cache can't be used. */
    fun open(picked: Uri): PickedBackup {
        val channel = openZip(picked)
        return channel.use {
            try {
                OpenBackupZip(channel, limits).let(::look)
            } catch (e: UnreadableZipException) {
                when (e.problem) {
                    ZipProblem.NOT_SEEKABLE -> PickedBackup.NotSeekable
                    ZipProblem.NOT_A_ZIP -> PickedBackup.NoBackup
                    else -> PickedBackup.Damaged
                }
            } catch (e: UnreadableMusicListException) {
                if (e.problem == MusicListProblem.NEWER_VERSION) PickedBackup.NewerVersion else PickedBackup.Damaged
            }
        }
    }

    private fun look(zip: OpenBackupZip): PickedBackup {
        val main = zip.appFile(MAIN_FILE)
        val list = zip.readMusicList() ?: return if (main == null) PickedBackup.NoBackup else PickedBackup.Small
        if (main == null) return PickedBackup.Damaged
        val counts = count(zip, zip.songsOf(list))
        val smallZip = notes.newSmallZip()
        var isDone = false
        try {
            val damaged = copySmallFiles(zip, smallZip)
            isDone = MAIN_FILE !in damaged
            return if (isDone) PickedBackup.Full(smallZip, damaged, list.leftOut, counts) else PickedBackup.Damaged
        } finally {
            if (!isDone) smallZip.delete()
        }
    }

    /** Returns the names of files that can't be read. Each is read once before it is copied, so none gets there half. */
    private fun copySmallFiles(zip: OpenBackupZip, smallZip: File): Set<String> {
        val damaged = HashSet<String>()
        ZipOutputStream(smallZip.outputStream().buffered()).use { output ->
            for (name in FullBackupPlan.APP_FILES - MusicList.FILE_NAME) {
                val entry = zip.appFile(name) ?: continue
                try {
                    if (entry.problem != null) throw damagedZip("$name: ${entry.problem}")
                    zip.open(entry, limits.smallFileBytes.getValue(name)).use { it.copyTo(Nowhere) }
                } catch (e: UnreadableZipException) {
                    damaged += name
                    continue
                }
                output.putNextEntry(ZipEntry(name))
                zip.open(entry).use { it.copyTo(output) }
                output.closeEntry()
            }
        }
        return damaged
    }

    private object Nowhere : OutputStream() {
        override fun write(byte: Int) = Unit
        override fun write(bytes: ByteArray, at: Int, count: Int) = Unit
    }

    private fun count(zip: OpenBackupZip, songs: List<SongInZip>): RestoreCounts {
        val good = songs.filter { it.problem == null }
        val placement = placementOf(filesOnPhone())
        val places = placement.place(good.map { it.song })
        val brokenHere = placement.findHere(songs.filter { it.problem != null }.map { it.song }, good.map { it.song }).count { it != null }
        val isBad = BooleanArray(good.size) { places[it] is SongPlace.Add && zip.problemOfContent(good[it].entry!!) != null }
        fun placeOf(index: Int): SongPlace? = places[index].takeUnless { isBad[index] || it is SongPlace.Twin && isBad[it.first] }
        val counted = good.indices.map(::placeOf)
        val songBytes = good.indices.filter { counted[it] is SongPlace.Add }.sumOf { good[it].song.sizeBytes }
        val lyricsBytes = good.indices.filter { counted[it] is SongPlace.Add || counted[it] is SongPlace.HereAlready }
            .mapNotNull { good[it].song.lyrics }.distinct().sumOf { it.sizeBytes }
        val check = room.checkOnPhone(songBytes + lyricsBytes).takeIf { it.problem == null } ?: room.checkOnPhone(songBytes)
        return RestoreCounts(
            toAdd = counted.count { it is SongPlace.Add },
            hereAlready = counted.count { it is SongPlace.HereAlready } + brokenHere,
            inTheWay = counted.count { it is SongPlace.InTheWay },
            twins = counted.count { it is SongPlace.Twin },
            notRestorable = songs.size - good.size - brokenHere + counted.count { it == null },
            toOtherFolder = counted.count { it is SongPlace.Add && it.isOtherFolder },
            songBytes = songBytes,
            neededBytes = check.neededBytes,
            freeBytes = check.freeBytes,
        )
    }

    companion object {
        private const val MAIN_FILE = "backup.json"

        internal fun placementOnThisPhone(present: List<PresentFile>): MusicPlacement {
            @Suppress("DEPRECATION") // Only for the text of the path; nothing is written there.
            val phoneRoot = Environment.getExternalStorageDirectory().path
            return MusicPlacement(present, phoneRoot, MusicPlacement.soundFoldersOf(Build.VERSION.SDK_INT), SongContent::nameOnPhone)
        }
    }
}
