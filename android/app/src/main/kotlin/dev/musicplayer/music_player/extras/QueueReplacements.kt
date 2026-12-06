package dev.musicplayer.music_player.extras

/** A queue the playback service set up by itself (not on the app's command), as the whole library shuffled. */
data class QueueReplacement(val songIds: List<Long>, val source: String)

/**
 * Tells the app when the playback service replaced the queue itself: the widget's "Shuffle all"
 * and Android Auto's Library › Shuffle all. Without it the app's "Playing from", shuffle and
 * queue page would keep showing the old list.
 *
 * The change is kept until the app has it: [onChanged] delivers it while the app runs (and
 * [clear] drops it once delivered), and [take] hands it over at start-up when the app was not
 * running, like [OpenRequests].
 */
class QueueReplacements {
    @Volatile
    private var pending: QueueReplacement? = null

    /** Called (on the thread that reported) with each new change while the app runs. */
    @Volatile
    var onChanged: ((QueueReplacement) -> Unit)? = null

    /** The service replaced the queue with [songIds] (the app's song ids, in queue order). */
    fun report(songIds: List<Long>, source: String) {
        val change = QueueReplacement(songIds, source)
        pending = change
        onChanged?.invoke(change)
    }

    /** The app has [change]: forget it, unless a newer one came meanwhile. */
    @Synchronized
    fun clear(change: QueueReplacement) {
        if (pending === change) pending = null
    }

    /** The last change the app has not received, once. */
    @Synchronized
    fun take(): QueueReplacement? {
        val change = pending
        pending = null
        return change
    }

    companion object {
        const val WIDGET_SHUFFLE_ALL = "widgetShuffleAll"
        const val CAR_SHUFFLE_ALL = "carShuffleAll"

        val inThisProcess = QueueReplacements()
    }
}
