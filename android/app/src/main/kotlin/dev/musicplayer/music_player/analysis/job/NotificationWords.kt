package dev.musicplayer.music_player.analysis.job

import android.content.Context

/**
 * A text from strings.xml with its values filled in, free of Android so the notifications' words can be unit
 * tested. A value may itself be [NotificationWords] (one text inside another). [pluralCount] set: [id] is a
 * `<plurals>` resource, and the count picks its form ("1 song", "5 songs").
 */
data class NotificationWords(val id: Int, val values: List<Any> = emptyList(), val pluralCount: Int? = null) {
    fun resolve(context: Context): String {
        val filled = values.map { if (it is NotificationWords) it.resolve(context) else it }.toTypedArray()
        return if (pluralCount == null) context.getString(id, *filled)
        else context.resources.getQuantityString(id, pluralCount, *filled)
    }

    companion object {
        fun text(id: Int, vararg values: Any) = NotificationWords(id, values.toList())

        fun plural(id: Int, count: Int, vararg values: Any) = NotificationWords(id, values.toList(), count)

        /**
         * Done ÷ total in whole percent, rounded down like the bar, so it never says 100% before the last one is done.
         */
        fun percentOf(done: Int, total: Int): Int = if (total <= 0) 0 else (done.toLong() * 100 / total).toInt()
    }
}
