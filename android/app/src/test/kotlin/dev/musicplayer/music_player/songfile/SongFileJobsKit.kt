package dev.musicplayer.music_player.songfile

import android.net.Uri
import dev.musicplayer.music_player.songfile.MakerKit.Companion.NAME
import dev.musicplayer.music_player.songfile.MakerKit.Companion.PLAIN
import dev.musicplayer.music_player.songfile.MakerKit.Companion.SONG
import java.io.IOException

/** [SongFileJobs] with a made-up maker: a test says what happens during a save. */
class SongFileJobsKit(notedEnd: SongFileState? = null) {
    var scheduled = 0

    /** Why no worker will come. */
    var scheduleError: Throwable? = null

    /** What was called, in order: "clean up", "save Name.mp3", "copy Name.mp3", "forget Name.mp3". */
    val calls = ArrayList<String>()
    var work: (isCancelled: () -> Boolean, onProgress: (Int?) -> Unit) -> SongFileOutcome = { _, _ -> saved() }
    var onCleanUp: () -> Unit = {}

    /** What a later process would read. */
    var noted: SongFileState? = notedEnd

    val jobs = SongFileJobs(
        schedule = { onFailure ->
            scheduled++
            scheduleError?.let(onFailure)
        },
        save = { order, isCancelled, onProgress ->
            calls += "save ${order.fileName}"
            work(isCancelled, onProgress)
        },
        saveAgain = { _, order, isCancelled, onProgress ->
            calls += "copy ${order.fileName}"
            work(isCancelled, onProgress)
        },
        forget = { calls += "forget ${it.note.fileName}" },
        cleanUp = {
            calls += "clean up"
            onCleanUp()
        },
        notedEnd = notedEnd,
        noteEnd = { noted = it },
    )

    fun start(songId: Long = SONG_ID, fileName: String = NAME) = jobs.start(order(fileName), songId, TITLE)

    fun run() = jobs.runWaiting { false }

    companion object {
        const val SONG_ID = 7L
        const val TITLE = "Paper Lanterns"
        val MADE = MadeSongFile(UnfinishedSongFile("id", NAME, null, "suzu-id.mp3", 0, "this run"), SongStamp(5_000, 1), 180_000, emptySet())

        fun order(fileName: String = NAME) = SongFileOrder(SONG, fileName, treeUri = null, PLAIN, withEqualizer = false)

        fun saved() = SongFileOutcome.Saved(
            SavedSongFile(Uri.parse("content://media/external/audio/media/70"), NAME, bytes = 5_000, mediaStoreId = 70),
            setOf(SongFileTagPart.TITLE),
        )

        fun failed(made: MadeSongFile?, problem: SongFileProblem = SongFileProblem.NO_SPACE) =
            SongFileOutcome.Failed(problem, made, IOException("made up"))

        fun running(percent: Int?, fileName: String = NAME) = SongFileState.Running(SONG_ID, TITLE, fileName, treeUri = null, withEqualizer = false, percent)
    }
}
