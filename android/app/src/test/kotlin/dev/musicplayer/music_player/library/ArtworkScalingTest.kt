package dev.musicplayer.music_player.library

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class ArtworkScalingTest {
    @Test
    fun sampleSizeKeepsTheLongerSideAtLeastTheTarget() {
        assertEquals(4, ArtworkScaling.sampleSize(2000, 2000, 300))
        assertEquals(1, ArtworkScaling.sampleSize(500, 500, 300))
        // The longer side ends at 300: 4000 / 8 = 500 is still enough, 4000 / 16 is not.
        assertEquals(8, ArtworkScaling.sampleSize(4000, 1200, 300))
    }

    /** Such a file is small, but decoded whole it takes hundreds of megabytes. */
    @Test
    fun aVeryLongNarrowPictureIsDecodedSmall() {
        for ((width, height) in listOf(959 to 65_000, 65_000 to 2_100, 1 to 65_000)) {
            val sample = ArtworkScaling.sampleSize(width, height, 480)
            assertTrue("$width x $height at 1/$sample", maxOf(width, height) / sample in 480 until 960)
        }
    }

    @Test
    fun fitInsideScalesTheLongerSideDownKeepingTheShape() {
        assertEquals(ArtworkScaling.PixelSize(300, 150), ArtworkScaling.fitInside(1000, 500, 300))
        assertEquals(ArtworkScaling.PixelSize(150, 300), ArtworkScaling.fitInside(500, 1000, 300))
    }

    @Test
    fun aCoverTooBigForTheMemoryIsNoCoverWhereAnErrorWouldEndTheApp() {
        assertNull(ArtworkLoader.orNoneIfTooBig<ByteArray> { throw OutOfMemoryError("made up") })
        assertEquals(1, ArtworkLoader.orNoneIfTooBig { 1 })
    }

    @Test
    fun fitInsideNeverScalesUp() {
        assertEquals(ArtworkScaling.PixelSize(200, 100), ArtworkScaling.fitInside(200, 100, 300))
    }
}
