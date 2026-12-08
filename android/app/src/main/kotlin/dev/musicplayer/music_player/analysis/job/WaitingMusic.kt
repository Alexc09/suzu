package dev.musicplayer.music_player.analysis.job

/** Reads the length in ms of every song on the phone by MediaStore id (0: MediaStore has none); null when it can't. */
fun interface SongLengthSource {
    fun read(): Map<Long, Long>?
}

/**
 * How much music waits for a full analysis. All lengths are read at once and kept; they are read
 * again only when a song waits that was not looked up yet (new songs were queued), never per song.
 */
class WaitingMusic(private val source: SongLengthSource) {
    private var lengthsMs: Map<Long, Long> = emptyMap()
    private var averageMs = 0L

    /** Songs that were not on the phone at the last read. */
    private var missing: Set<Long> = emptySet()

    /**
     * The summed length of [state]'s waiting full analyses. The song being analysed counts whole until it
     * is finished. A song without a length counts as the average song on the phone; one that is no
     * longer on the phone counts nothing, as it fails at once. Null when the lengths can't be read,
     * or no song on the phone has one. May read MediaStore: call it off the main thread.
     */
    @Synchronized
    fun leftMs(state: AnalysisJobState): Long? {
        val waiting = state.pending.filterNot { it in state.fillIn }
        if (waiting.any { it !in lengthsMs && it !in missing }) {
            lengthsMs = source.read() ?: return null
            missing = waiting.filterTo(HashSet()) { it !in lengthsMs }
            val known = lengthsMs.values.filter { it > 0 }
            averageMs = if (known.isEmpty()) 0L else known.sum() / known.size
        }
        return waiting.sumOf { id ->
            val length = lengthsMs[id] ?: return@sumOf 0L
            if (length > 0) length else averageMs.takeIf { it > 0 } ?: return null
        }
    }
}
