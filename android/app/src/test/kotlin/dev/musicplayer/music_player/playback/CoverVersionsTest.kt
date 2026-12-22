package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Test

class CoverVersionsTest {
    private val covers = CoverVersions()

    @Test
    fun onlyTheSongsWithAnotherCoverGetANewVersion() {
        listOf(1L, 2L, 3L).forEach { covers.remember(it, 50) }
        val before = listOf(1L, 2L, 3L).map(covers::of)

        covers.onCoversChanged(listOf(1, 2))

        assertNotEquals(before[0], covers.of(1))
        assertNotEquals(before[1], covers.of(2))
        assertEquals(before[2], covers.of(3))
        assertNull(covers.of(4))
    }

    @Test
    fun listenersHearOfManySongsOnceAndReadTheNewVersions() {
        val heard = mutableListOf<List<String?>>()
        val listener: () -> Unit = { heard += listOf(covers.of(1), covers.of(2)) }
        covers.addListener(listener)

        covers.onCoversChanged(emptyList())
        covers.onCoversChanged(listOf(1, 2))
        covers.removeListener(listener)
        covers.onCoversChanged(listOf(1))

        assertEquals(listOf(listOf<String?>("0.1", "0.1")), heard)
    }
}
