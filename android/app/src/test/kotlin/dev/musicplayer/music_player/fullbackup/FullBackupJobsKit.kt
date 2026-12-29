package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.net.Uri
import dev.musicplayer.music_player.songfile.FakePickedFolder
import dev.musicplayer.music_player.songfile.PickedFolderSongFileTarget
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.songfile.SongStamp
import java.io.ByteArrayInputStream
import java.io.File
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment

/** One process of the app after another, all with the same folder and disk; the save is the real one. */
class FullBackupJobsKit {
    val app: Application = RuntimeEnvironment.getApplication()
    val folder: FakePickedFolder = Robolectric.setupContentProvider(FakePickedFolder::class.java, FakePickedFolder.AUTHORITY)

    /** Called at each step of a save, before the job hears of it. */
    var onStep: () -> Unit = {}

    /** In place of the real save. */
    var save: ((isStopped: () -> Boolean, onProgress: (Int, Long) -> Unit) -> FullBackupEnd)? = null

    inner class Process(private val run: String, turn: FullBackupTurn = FullBackupTurn()) {
        val notes = FullBackupNotes(app, run)
        var scheduled = 0

        /** Why no worker will come. */
        var scheduleError: Throwable? = null
        private val targetOf = { uri: Uri -> PickedFolderSongFileTarget(app.contentResolver, uri) }
        private val cleanup = FullBackupCleanup(notes, targetOf)

        val jobs = FullBackupJobs(
            note = FullBackupStateNote(app),
            schedule = { onFailure ->
                scheduled++
                scheduleError?.let(onFailure)
            },
            save = { order, isStopped, onProgress ->
                save?.invoke(isStopped) { done, copied ->
                    onProgress(FullBackupStep(done, SONGS.size, copied, order.request.songBytes))
                } ?: realSave().save(order.request, isStopped) { step ->
                    folder.steps.step()
                    onStep()
                    onProgress(step)
                }
            },
            cleanUp = cleanup::cleanUp,
            takeInterrupted = cleanup::takeInterrupted,
            turn = turn,
        )

        private fun realSave() = FullBackupSave(
            app.contentResolver,
            notes,
            DIRECTORY_LIMITS,
            SongFileRoom(File("/data/app/no_backup/full-backup"), freeBytesIn = { null }, mounts = { "" }),
            openSong = { song, _ ->
                folder.steps.step()
                MadeUpSong(madeUpBytes(song.mediaStoreId.toInt(), SONG_BYTES))
            },
            isDeleted = { false },
            targetOf = targetOf,
            syncToDisk = { folder.steps.step() },
        )

        fun order(): FullBackupOrder {
            val zip = notes.newSmallZip().apply { writeBytes(javaZip(mapOf("backup.json" to madeUpBytes(1, 3_000)))) }
            return FullBackupOrder(FullBackupRequest(FakePickedFolder.TREE, zip, SONGS, SONGS.size * SONG_BYTES.toLong(), MAX_LIST_BYTES), DIRECTORY_LIMITS)
        }

        fun run() = jobs.runWaiting { false }

        val end get() = (jobs.state.value as? FullBackupState.Ended)?.end
    }

    fun names() = folder.filesOnStorage().keys

    fun smallZips() = FullBackupNotes(app).smallZipFolder.listFiles().orEmpty().size

    private class MadeUpSong(bytes: ByteArray) : OpenBackupSong {
        override val input = ByteArrayInputStream(bytes)
        private val size = bytes.size.toLong()
        override fun stamp() = SongStamp(size, 1)
        override fun close() = Unit
    }

    companion object {
        private const val SONG_BYTES = 300_000
        val SONGS = listOf("a", "b", "c").mapIndexed { index, title -> BackupSong(index + 1L, "/storage/emulated/0/Music/$title.mp3", title) }
    }
}
