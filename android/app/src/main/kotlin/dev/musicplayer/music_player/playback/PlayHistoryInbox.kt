package dev.musicplayer.music_player.playback

import android.content.Context
import android.util.Log
import java.io.File
import java.io.IOException
import java.util.UUID
import java.util.concurrent.CopyOnWriteArraySet

/** A finished song waiting in the inbox. [key] is unique, so Flutter can save it only once. */
data class RecordedPlay(
    val key: String,
    val songId: Long,
    val startedAtMs: Long,
    val playedMs: Long,
    val isCompleted: Boolean,
)

/**
 * Finished songs wait here, one small file each, until Flutter has saved them in its database
 * and confirms them. The playback service records every play here because it runs whether or
 * not the Flutter screen exists: with the app swiped away, plays wait until the next start.
 * Same take-then-confirm pattern as the analysis results (docs/architecture.md).
 */
class PlayHistoryInbox(
    private val folder: File,
    private val newKey: () -> String = { UUID.randomUUID().toString() },
) {
    /** Told about each new play, on the thread that recorded it. */
    fun interface Listener {
        fun onPlayRecorded(play: RecordedPlay)
    }

    private val listeners = CopyOnWriteArraySet<Listener>()

    fun addListener(listener: Listener) {
        listeners += listener
    }

    fun removeListener(listener: Listener) {
        listeners -= listener
    }

    /** Saves the play (written to a temporary file, then renamed, so a file is never half written). */
    fun add(song: FinishedSong): RecordedPlay {
        val play = RecordedPlay(newKey(), song.songId, song.startedAtMs, song.playedMs, song.isCompleted)
        synchronized(this) {
            folder.mkdirs()
            val temporary = File(folder, play.key + TEMPORARY_SUFFIX)
            temporary.writeText(encode(play))
            if (!temporary.renameTo(File(folder, play.key + SUFFIX))) {
                temporary.delete()
                throw IOException("Could not save play ${play.key} in $folder")
            }
        }
        listeners.forEach { it.onPlayRecorded(play) }
        return play
    }

    /** Up to [maxCount] waiting plays, oldest first. They stay until [confirm]. */
    @Synchronized
    fun waiting(maxCount: Int): List<RecordedPlay> {
        val files = folder.listFiles { file -> file.name.endsWith(SUFFIX) } ?: return emptyList()
        return files.mapNotNull(::read)
            .sortedWith(compareBy(RecordedPlay::startedAtMs, RecordedPlay::key))
            .take(maxCount)
    }

    /** Forgets these plays: Flutter has saved them. Unknown keys are ignored. */
    @Synchronized
    fun confirm(keys: Collection<String>) {
        for (key in keys) {
            require(isSafeKey(key)) { "Play key \"$key\" is not one this inbox made" }
            File(folder, key + SUFFIX).delete()
        }
    }

    private fun read(file: File): RecordedPlay? {
        val play = decode(file.name.removeSuffix(SUFFIX), file.readText())
        // Only this class writes these files, through a rename; a bad one means a bug. Keep it
        // for a look, but don't let it block the others.
        if (play == null) Log.e(TAG, "Unreadable play file ${file.name}")
        return play
    }

    companion object {
        private const val TAG = "PlayHistoryInbox"
        private const val SUFFIX = ".play"
        private const val TEMPORARY_SUFFIX = ".tmp"
        private const val FOLDER_NAME = "play-inbox"
        private const val COMPLETED = "completed"
        private const val SKIPPED = "skipped"
        private val SAFE_KEY = Regex("[A-Za-z0-9-]+")

        @Volatile
        private var shared: PlayHistoryInbox? = null

        /**
         * The service writes and the bridge reads; both run in this app's process, so a
         * process-wide instance is the one place they can share it (like [KnownSongs]).
         * Not backed up: plays are moved into Flutter's database within moments.
         */
        fun inThisProcess(context: Context): PlayHistoryInbox =
            shared ?: synchronized(this) {
                shared ?: PlayHistoryInbox(File(context.noBackupFilesDir, FOLDER_NAME)).also { shared = it }
            }

        internal fun isSafeKey(key: String): Boolean = SAFE_KEY.matches(key)

        internal fun encode(play: RecordedPlay): String = listOf(
            play.songId,
            play.startedAtMs,
            play.playedMs,
            if (play.isCompleted) COMPLETED else SKIPPED,
        ).joinToString("\n")

        internal fun decode(key: String, text: String): RecordedPlay? {
            val parts = text.split("\n")
            if (parts.size != 4) return null
            val songId = parts[0].toLongOrNull() ?: return null
            val startedAtMs = parts[1].toLongOrNull() ?: return null
            val playedMs = parts[2].toLongOrNull() ?: return null
            val isCompleted = when (parts[3]) {
                COMPLETED -> true
                SKIPPED -> false
                else -> return null
            }
            return RecordedPlay(key, songId, startedAtMs, playedMs, isCompleted)
        }
    }
}
