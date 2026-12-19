package dev.musicplayer.music_player.extras

import android.content.Intent

/**
 * What a tap on a widget's cover or title asked the app to open ([EXTRA_OPEN]). MainActivity hands
 * every start intent to [onIntent]; Flutter asks with [take] at start-up, and is told by
 * [onChanged] while it runs. Asking clears the request, so it opens once. A file opened from another
 * app comes the same way ([fileOf], from openfile/OpenFileActivity).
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
        // MainActivity is exported: files come only through OpenFileActivity, which checks them.
        if (!target.startsWith(FILE_PREFIX)) request(target)
    }

    fun request(target: String) {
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

        /** The chords of a song (the chords notification); Flutter opens them if the song plays. */
        fun chordsOf(songId: Long): String = "chords:$songId"

        private const val FILE_PREFIX = "file:"

        /** Play the file that another app opened: its id in openfile/OpenedFiles. */
        fun fileOf(songId: Long): String = "$FILE_PREFIX$songId"

        val inThisProcess = OpenRequests()
    }
}
