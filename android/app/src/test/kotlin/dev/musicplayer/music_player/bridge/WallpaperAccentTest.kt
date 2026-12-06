package dev.musicplayer.music_player.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WallpaperAccentTest {
    @Test
    fun belowAndroid12ThereIsNoColourAndNothingIsRead() {
        assertNull(WallpaperAccent.of(30) { error("must not be read") })
    }

    @Test
    fun androidTwelveGivesTheColourAsAnUnsignedArgbNumber() {
        // Opaque blue 0xFF3366CC is a negative Int on Android.
        assertEquals(0xFF3366CCL, WallpaperAccent.of(31) { 0xFF3366CC.toInt() })
        assertEquals(0xFF3366CCL, WallpaperAccent.of(36) { 0xFF3366CC.toInt() })
    }
}
