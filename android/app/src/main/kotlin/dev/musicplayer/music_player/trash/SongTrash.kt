package dev.musicplayer.music_player.trash

/** Where song files are moved to the trash and back. [MediaStoreTrashStore] on a phone. */
interface TrashStore {
    /** Whether the song's file is in the trash now; null when the media store has no such song. */
    fun isTrashed(mediaStoreId: Long): Boolean?

    /** Whether the app may change this file without asking (it holds a write grant). */
    fun canChangeWithoutAsking(mediaStoreId: Long): Boolean

    /** Moves the file in or out of the trash at once. False when Android refused it. */
    fun setTrashed(mediaStoreId: Long, trashed: Boolean): Boolean

    /** Shows Android's own prompt once for all [mediaStoreIds]. True when the user allowed it. */
    suspend fun askToSetTrashed(mediaStoreIds: List<Long>, trashed: Boolean): Boolean
}

/** The songs now in the asked state, and whether this Android version has a trash at all. */
data class TrashOutcome(val changedIds: List<Long>, val isSupported: Boolean)

/**
 * Moves songs to Android's trash (Android 11+, kept 30 days) and back. Songs already in the
 * asked state count as changed. Files the app may change are moved at once; the rest go in one
 * system prompt, so the user is asked at most once per call.
 */
class SongTrash(private val store: TrashStore, private val sdkInt: Int) {
    suspend fun moveToTrash(mediaStoreIds: List<Long>): TrashOutcome = setTrashed(mediaStoreIds, trashed = true)

    suspend fun restoreFromTrash(mediaStoreIds: List<Long>): TrashOutcome = setTrashed(mediaStoreIds, trashed = false)

    private suspend fun setTrashed(mediaStoreIds: List<Long>, trashed: Boolean): TrashOutcome {
        if (sdkInt < FIRST_SDK_WITH_TRASH) return TrashOutcome(emptyList(), isSupported = false)
        val ids = mediaStoreIds.distinct()
        val toChange = ids.filter { store.isTrashed(it) == !trashed }
        val needPrompt = toChange.filterNot { id ->
            store.canChangeWithoutAsking(id) && store.setTrashed(id, trashed)
        }
        if (needPrompt.isNotEmpty()) store.askToSetTrashed(needPrompt, trashed)
        // Read the state back: the prompt may have been refused, or a file may be gone.
        return TrashOutcome(ids.filter { store.isTrashed(it) == trashed }, isSupported = true)
    }

    companion object {
        /** Android 11 (R) added the media store's trash. */
        const val FIRST_SDK_WITH_TRASH = 30
    }
}
