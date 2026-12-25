package dev.musicplayer.music_player.analysis.chords.library

import android.content.Context
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordNotification
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.language.AppLanguage

/** The one notification of the run over all songs, in the words and look of [ChordNotification]. */
class LibraryChordsNotification(context: Context) {
    private val notification = WorkNotification(context, WorkNotification.LIBRARY_CHORDS_ID)
    private val words = AppLanguage.inThisProcess(context)

    /** Android refuses this while the app is in the background; the worker then runs in pieces of about 10 minutes. */
    suspend fun tryPromote(worker: CoroutineWorker, look: Look): Boolean = notification.tryPromote(worker) { builder ->
        ChordNotification.fill(builder, look.title.resolve(words), look.text.resolve(words), look.percent)
    }

    /** See [WorkNotification.followLanguage]. */
    suspend fun followLanguage(worker: CoroutineWorker) = notification.followLanguage(worker)

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    data class Look(val title: NotificationWords, val text: NotificationWords, val percent: Int)

    companion object {
        /** "18% · 120 of 640 songs". Null when no song is left. */
        fun lookOf(state: LibraryChordsState, isAfterSongAnalysis: Boolean): Look? {
            if (LibraryChordsPlan.next(state) == null) return null
            val percent = NotificationWords.percentOf(state.doneCount, state.totalCount)
            return Look(
                NotificationWords.plural(R.plurals.chords_notification_run_title, state.totalCount, percent, state.doneCount, state.totalCount),
                NotificationWords.text(
                    when {
                        isAfterSongAnalysis -> R.string.chords_notification_text_after_analysis
                        state.model == ChordModel.FAST -> R.string.chords_notification_text_fast
                        else -> R.string.chords_notification_text_detailed
                    },
                ),
                percent,
            )
        }
    }
}
