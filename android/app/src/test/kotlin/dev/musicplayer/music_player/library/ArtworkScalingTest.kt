package dev.musicplayer.music_player.library

import org.junit.Assert.assertEquals
import org.junit.Test

class ArtworkScalingTest {
    @Test
    fun sampleSizeKeepsBothSidesAtLeastTheTarget() {
        assertEquals(4, ArtworkScaling.sampleSize(2000, 2000, 300))
        assertEquals(1, ArtworkScaling.sampleSize(500, 500, 300))
        // The short side decides: 1200 / 4 = 300 is still enough, 1200 / 8 is not.
        assertEquals(4, ArtworkScaling.sampleSize(4000, 1200, 300))
    }

    @Test
    fun fitInsideScalesTheLongerSideDownKeepingTheShape() {
        assertEquals(ArtworkScaling.PixelSize(300, 150), ArtworkScaling.fitInside(1000, 500, 300))
        assertEquals(ArtworkScaling.PixelSize(150, 300), ArtworkScaling.fitInside(500, 1000, 300))
    }

    @Test
    fun fitInsideNeverScalesUp() {
        assertEquals(ArtworkScaling.PixelSize(200, 100), ArtworkScaling.fitInside(200, 100, 300))
    }
}
