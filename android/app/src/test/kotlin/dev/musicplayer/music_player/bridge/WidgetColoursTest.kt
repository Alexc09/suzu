package dev.musicplayer.music_player.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class WidgetColoursTest {
    @Test
    fun eightArgbValuesBecomeTheWidgetColours() {
        // Dart sends ARGB as unsigned numbers, e.g. opaque white 0xFFFFFFFF.
        val colours = PlayerBridge.coloursOf(listOf(0xFF112233L, 2, 3, 4, 5, 6, 7, 0xFFFFFFFFL))
        assertEquals(0xFF112233.toInt(), colours.surfaceContainer)
        assertEquals(-1, colours.surfaceContainerHigh)
        assertEquals(2, colours.onSurface)
    }

    @Test
    fun anyOtherCountIsRefused() {
        assertThrows(IllegalArgumentException::class.java) { PlayerBridge.coloursOf(listOf(1L, 2L)) }
    }
}
