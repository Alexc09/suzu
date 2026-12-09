package dev.musicplayer.music_player.extras

import android.content.Intent

/**
 * What a tap on a widget's cover or title asked the app to open ([EXTRA_OPEN]). MainActivity hands
 * every start intent to [onIntent]; Flutter asks with [take] at start-up, and is told by
 * [onChanged] while it runs. Asking clears the request, so it opens once.
 */
class OpenRequests {
    @Volatile
    private var pending: String? = null

    /** Called (on the main thread) when a new request arrived while the app runs. */
    @Volatile
    var onChanged: (() -> Unit)? = null

    fun onIntent(intent: Intent?) {
        val target = intent?.getStringExtra(EXTRA_OPEN) ?: return
        // So turning the screen does not open it again.
        intent.removeExtra(EXTRA_OPEN)
        pending = target
        onChanged?.invoke()
    }

    fun take(): String? {
        val target = pending
        pending = null
        return target
    }

    companion object {
        /** Same as the widget's PendingIntent extra (widget/PlayerWidgets). */
        const val EXTRA_OPEN = "dev.musicplayer.music_player.OPEN"

        const val NOW_PLAYING = "now_playing"

        /** The chords of a song (the notification "Analysing chords"); Flutter opens them if the song plays. */
        fun chordsOf(songId: Long): String = "chords:$songId"

        val inThisProcess = OpenRequests()
    }
}
