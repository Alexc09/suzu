package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.net.Uri
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.songfile.Steps
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.SeekableByteChannel
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment

/** One process of the app after another, all with the same phone and backup; the restore is the real one. */
internal class SongRestoreJobsKit {
    val app: Application = RuntimeEnvironment.getApplication()
    var storage = newPhone()
        private set
    var freeBytes: Long? = null
    val songs = listOf(
        "$PHONE/Music/Pop/one.mp3" to madeUpSong(1),
        "$PHONE/Songs/two.mp3" to madeUpSong(2),
        "$PHONE/Music/here.mp3" to madeUpSong(3),
        "$PHONE/Music/blocked.mp3" to madeUpSong(4),
    )
    var zip = fullBackup(songs)

    private fun newPhone() = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")

    /** A phone with one song of the backup, another file in the way of one, and nothing of the app. */
    fun reset() {
        storage = newPhone()
        storage.addFile("$PHONE/Music/here.mp3", songs[2].second)
        storage.addFile("$PHONE/Music/blocked.mp3", madeUpBytes(9, 500))
        for (name in listOf("unfinished_restored_songs", "waiting_restore", "song_restore_state")) {
            app.getSharedPreferences(name, 0).edit().clear().commit()
        }
        folders().forEach { it.deleteRecursively() }
        WrittenSongsNote(app).forgetAll()
    }

    /** Of [WaitingRestoreNote]. */
    fun folders(): List<File> = File(app.noBackupFilesDir, "full-backup-restore").listFiles().orEmpty().toList()

    /** The songs that a restore put there, each checked to be whole; a half one fails. */
    fun newSongs(ignoringHalf: Boolean = false): Set<String> {
        val whole = mapOf("$PHONE/Music/Pop/one.mp3" to songs[0].second, "$PHONE/Music/Songs/two.mp3" to songs[1].second)
        val new = storage.everything() - setOf("$PHONE/Music/here.mp3", "$PHONE/Music/blocked.mp3")
        if (ignoringHalf) return new.keys.filterNot { ".pending" in it }.toSet()
        for ((path, bytes) in new) check(whole[path].contentEquals(bytes)) { "$path is not a whole song" }
        return new.keys
    }

    private inner class SteppedZip(private val bytes: BytesChannel) : SeekableByteChannel by bytes {
        override fun read(into: ByteBuffer): Int {
            storage.steps.step()
            return bytes.read(into)
        }
    }

    inner class Process(val run: String, turn: FullBackupTurn = FullBackupTurn()) {
        private val written = WrittenSongsNote(app) { storage.steps.around { it.fd.sync() } }
        val waiting = WaitingRestoreNote(app, run, written) { storage.steps.around { it.fd.sync() } }
        private val notes = SongRestoreNotes(app, run)
        private val target get() = RestoredSongTarget(app.contentResolver, app.packageName)
        val opener = { limits: RestoreLimits ->
            FullBackupOpener(limits, notes, room(), ::openZip, PhoneSongFiles(app.contentResolver)::read, ::placement)
        }

        /** In place of the real restore. */
        var restore: ((isStopped: () -> Boolean, onProgress: (SongRestoreProgress) -> Unit) -> SongRestoreEnd)? = null
        var scheduled = 0

        val jobs = SongRestoreJobs(
            note = SongRestoreStateNote(app),
            schedule = { scheduled++ },
            restore = { order, isStopped, onProgress ->
                restore?.invoke(isStopped, onProgress) ?: SongRestorer(
                    order.limits, notes, written, target, room(), ::openZip, PhoneSongFiles(app.contentResolver)::read, ::placement,
                    syncToDisk = { storage.steps.step() },
                ).restore(order.zip, isStopped, onProgress)
            },
            waiting = waiting,
            cleanUp = { SongRestoreCleanup(notes, target).cleanUp() },
            turn = turn,
        )

        private fun room() = SongFileRoom(app.filesDir, freeBytesIn = { freeBytes })

        private fun placement(present: List<PresentFile>) = MusicPlacement(present, PHONE, MusicPlacement.soundFoldersOf(34), SongContent::nameOnPhone)

        @Suppress("UNUSED_PARAMETER")
        private fun openZip(uri: Uri): SeekableByteChannel = if (zip.isEmpty()) throw IOException("Gone") else SteppedZip(BytesChannel(zip))

        fun order(): SongRestoreOrder {
            val small = notes.newSmallZip().apply { writeBytes(SMALL_ZIP) }
            return SongRestoreOrder(waiting.begin(small), Uri.EMPTY, songCount = 2, RESTORE_LIMITS)
        }

        fun startAndRun() {
            check(jobs.start(order()))
            jobs.runWaiting { false }
        }

        val end get() = (jobs.state.value as? SongRestoreState.Ended)
    }

    /** What the next start of the app finds. */
    fun nextStart(run: String = "next") = Process(run).apply { jobs.tellOfEarlierRun() }

    fun restartSteps() {
        storage.steps = Steps()
    }

    companion object {
        const val PHONE = FakePhoneStorage.ROOT
        val SMALL_ZIP = javaZip(SMALL_FILES)
    }
}
