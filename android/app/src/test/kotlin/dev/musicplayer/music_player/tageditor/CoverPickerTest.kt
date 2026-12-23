package dev.musicplayer.music_player.tageditor

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.net.Uri
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.async
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.ByteArrayOutputStream
import kotlin.math.abs

/** "Choose an image…": what is saved for the picked image, with Android's own picture code. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CoverPickerTest {
    private val activity = Robolectric.buildActivity(Activity::class.java).get()

    private fun pick(image: ByteArray): CoverPicture? = runBlocking {
        val uri = Uri.parse("content://photos/1")
        shadowOf(activity.contentResolver).registerInputStream(uri, image.inputStream())
        val picker = CoverPicker(activity)
        val picked = async(start = CoroutineStart.UNDISPATCHED) { picker.pick() }
        picker.onActivityResult(4106, Activity.RESULT_OK, Intent().setData(uri))
        picked.await()
    }

    /** Red, green, blue and yellow quarters, as seen; [orientation] (Exif) says how they are stored. */
    private fun photo(width: Int, height: Int, orientation: Int): ByteArray {
        val isOnItsSide = orientation >= 5
        val storedWidth = if (isOnItsSide) height else width
        val storedHeight = if (isOnItsSide) width else height
        val bitmap = Bitmap.createBitmap(storedWidth, storedHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        for (row in 0..1) for (column in 0..1) {
            // Where this stored quarter is seen (Exif 2.3, tag 274: what row 0 and column 0 are).
            val (x, y) = when (orientation) {
                2 -> 1 - column to row
                3 -> 1 - column to 1 - row
                4 -> column to 1 - row
                5 -> row to column
                6 -> 1 - row to column
                7 -> 1 - row to 1 - column
                8 -> row to 1 - column
                else -> column to row
            }
            val left = column * storedWidth / 2f
            val top = row * storedHeight / 2f
            canvas.drawRect(left, top, left + storedWidth / 2f, top + storedHeight / 2f, Paint().apply { color = QUARTERS[y * 2 + x] })
        }
        return withOrientation(encoded(bitmap, Bitmap.CompressFormat.JPEG), orientation)
    }

    private fun encoded(bitmap: Bitmap, format: Bitmap.CompressFormat): ByteArray =
        ByteArrayOutputStream().also { bitmap.compress(format, 95, it) }.toByteArray()

    /** [jpeg] with an Exif part that holds only the orientation. */
    private fun withOrientation(jpeg: ByteArray, orientation: Int): ByteArray {
        val tiff = byteArrayOf(0x4D, 0x4D, 0, 0x2A, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation.toByte(), 0, 0, 0, 0, 0, 0)
        val exif = "Exif".toByteArray() + byteArrayOf(0, 0) + tiff
        val marker = byteArrayOf(0xFF.toByte(), 0xE1.toByte(), 0, (exif.size + 2).toByte())
        return jpeg.copyOf(2) + marker + exif + jpeg.copyOfRange(2, jpeg.size)
    }

    private fun assertSeen(message: String, width: Int, height: Int, cover: CoverPicture?) {
        val bitmap = BitmapFactory.decodeByteArray(cover!!.data, 0, cover.data.size)
        assertEquals(message, width to height, bitmap.width to bitmap.height)
        for ((i, colour) in QUARTERS.withIndex()) {
            val x = width / 4 + (i % 2) * width / 2
            val y = height / 4 + (i / 2) * height / 2
            assertNear("$message, quarter $i", colour, bitmap.getPixel(x, y))
        }
    }

    private fun assertNear(message: String, expected: Int, actual: Int) {
        val parts = listOf<(Int) -> Int>(Color::red, Color::green, Color::blue)
        assertTrue("$message: ${Integer.toHexString(actual)}", parts.all { abs(it(expected) - it(actual)) < 40 })
    }

    @Test
    fun aLargePhotoStandsAsItIsSeenInTheGallery() {
        for (orientation in 1..8) {
            assertSeen("orientation $orientation", 900, 1200, pick(photo(1200, 1600, orientation)))
        }
    }

    /** Not every reader of the song's cover follows the orientation in it. */
    @Test
    fun aSmallPhotoIsKeptAsItIsOnlyWhenItIsStoredUpright() {
        val upright = photo(300, 400, 1)
        assertArrayEquals(upright, pick(upright)!!.data)
        for (orientation in 2..8) {
            assertSeen("orientation $orientation", 300, 400, pick(photo(300, 400, orientation)))
        }
    }

    @Test
    fun theTransparentPartsOfALargePngAreWhite() {
        val bitmap = Bitmap.createBitmap(1600, 1600, Bitmap.Config.ARGB_8888)
        Canvas(bitmap).drawRect(0f, 0f, 800f, 1600f, Paint().apply { color = Color.RED })
        val cover = pick(encoded(bitmap, Bitmap.CompressFormat.PNG))!!
        assertEquals("image/jpeg", cover.mimeType)
        val saved = BitmapFactory.decodeByteArray(cover.data, 0, cover.data.size)
        assertNear("drawn", Color.RED, saved.getPixel(300, 600))
        assertNear("transparent", Color.WHITE, saved.getPixel(900, 600))
    }

    @Test
    fun aSmallTransparentPngStaysAsItIs() {
        val png = encoded(Bitmap.createBitmap(300, 300, Bitmap.Config.ARGB_8888), Bitmap.CompressFormat.PNG)
        assertArrayEquals(png, pick(png)!!.data)
    }

    private companion object {
        val QUARTERS = listOf(Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW)
    }
}
