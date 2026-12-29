package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertEquals
import org.junit.Test

class ModelThreadsTest {
    @Test
    fun `a phone with many cores gives a model all the threads it wants, and no more`() {
        assertEquals(4, ModelThreads.of(4, cores = 6))
        assertEquals(4, ModelThreads.of(4, cores = 8))
        assertEquals(4, ModelThreads.of(4, cores = 10))
        assertEquals(2, ModelThreads.of(2, cores = 8))
    }

    @Test
    fun `a phone with few cores keeps two free`() {
        assertEquals(2, ModelThreads.of(4, cores = 4))
        assertEquals(2, ModelThreads.of(2, cores = 4))
        assertEquals(1, ModelThreads.of(4, cores = 3))
    }

    @Test
    fun `there is always one thread`() {
        assertEquals(1, ModelThreads.of(4, cores = 2))
        assertEquals(1, ModelThreads.of(4, cores = 1))
    }
}
