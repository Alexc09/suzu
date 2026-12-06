package dev.musicplayer.music_player.trash

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SongTrashTest {
    /** A media store in memory: id → in the trash. The prompt answers [allow]. */
    private class FakeStore(
        val trashed: MutableMap<Long, Boolean>,
        val granted: Set<Long> = emptySet(),
        var allow: Boolean = true,
    ) : TrashStore {
        val prompts = mutableListOf<Pair<List<Long>, Boolean>>()
        val directChanges = mutableListOf<Long>()

        override fun isTrashed(mediaStoreId: Long): Boolean? = trashed[mediaStoreId]

        override fun canChangeWithoutAsking(mediaStoreId: Long) = mediaStoreId in granted

        override fun setTrashed(mediaStoreId: Long, trashed: Boolean): Boolean {
            directChanges += mediaStoreId
            this.trashed[mediaStoreId] = trashed
            return true
        }

        override suspend fun askToSetTrashed(mediaStoreIds: List<Long>, trashed: Boolean): Boolean {
            prompts += mediaStoreIds to trashed
            if (allow) mediaStoreIds.forEach { this.trashed[it] = trashed }
            return allow
        }
    }

    @Test
    fun movesEverySongToTheTrashWithOnePrompt() = runBlocking {
        val store = FakeStore(mutableMapOf(1L to false, 2L to false, 3L to false))

        val outcome = SongTrash(store, sdkInt = 34).moveToTrash(listOf(1L, 2L, 3L))

        assertEquals(TrashOutcome(listOf(1L, 2L, 3L), isSupported = true), outcome)
        assertEquals(listOf(listOf(1L, 2L, 3L) to true), store.prompts)
    }

    @Test
    fun filesTheAppMayChangeMoveAtOnceWithoutAPrompt() = runBlocking {
        val store = FakeStore(mutableMapOf(1L to true, 2L to true), granted = setOf(1L, 2L))

        val outcome = SongTrash(store, sdkInt = 34).restoreFromTrash(listOf(1L, 2L))

        assertEquals(listOf(1L, 2L), outcome.changedIds)
        assertTrue("no prompt when every file is granted", store.prompts.isEmpty())
        assertEquals(listOf(1L, 2L), store.directChanges)
    }

    @Test
    fun onlyTheSongsNotGrantedGoInThePrompt() = runBlocking {
        val store = FakeStore(mutableMapOf(1L to true, 2L to true, 3L to true), granted = setOf(2L))

        val outcome = SongTrash(store, sdkInt = 34).restoreFromTrash(listOf(1L, 2L, 3L))

        assertEquals(listOf(1L, 2L, 3L), outcome.changedIds)
        assertEquals(listOf(listOf(1L, 3L) to false), store.prompts)
    }

    @Test
    fun aRefusedPromptChangesNothingItAsked() = runBlocking {
        val store = FakeStore(mutableMapOf(1L to false, 2L to false), allow = false)

        val outcome = SongTrash(store, sdkInt = 34).moveToTrash(listOf(1L, 2L))

        assertTrue(outcome.changedIds.isEmpty())
        assertTrue(outcome.isSupported)
        assertEquals(mapOf(1L to false, 2L to false), store.trashed)
    }

    @Test
    fun songsAlreadyInTheTrashCountWithoutAPromptAndGoneSongsAreLeftOut() = runBlocking {
        val store = FakeStore(mutableMapOf(1L to true, 2L to false))

        val outcome = SongTrash(store, sdkInt = 34).moveToTrash(listOf(1L, 2L, 77L, 2L))

        assertEquals(listOf(1L, 2L), outcome.changedIds)
        assertEquals(listOf(listOf(2L) to true), store.prompts)
    }

    @Test
    fun androidTenHasNoTrash() = runBlocking {
        val store = FakeStore(mutableMapOf(1L to false))

        val outcome = SongTrash(store, sdkInt = 29).moveToTrash(listOf(1L))

        assertFalse(outcome.isSupported)
        assertTrue(outcome.changedIds.isEmpty())
        assertTrue(store.prompts.isEmpty())
        assertEquals(false, store.trashed[1L])
    }
}
