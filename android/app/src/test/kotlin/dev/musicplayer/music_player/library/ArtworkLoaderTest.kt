package dev.musicplayer.music_player.library

import android.app.Application
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.media.MediaMetadataRetriever
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import java.io.ByteArrayOutputStream

/** The pictures inside song files as the app, the widgets and the media card show them. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [SongWithPicture::class])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class ArtworkLoaderTest {
    private val loader = ArtworkLoader(ApplicationProvider.getApplicationContext<Application>())

    /** Red on the left, see-through on the right, in the full size and scaled down. */
    @Test
    fun theSeeThroughPartsOfAPngAreWhite() {
        val picture = Bitmap.createBitmap(400, 400, Bitmap.Config.ARGB_8888)
        Canvas(picture).drawRect(0f, 0f, 200f, 400f, Paint().apply { color = Color.RED })
        SongWithPicture.bytes = ByteArrayOutputStream().also { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
        for (size in listOf(400, 100)) {
            val jpeg = loader.load(1, size)!!
            for (shown in listOf(BitmapFactory.decodeByteArray(jpeg, 0, jpeg.size), loader.loadBitmap(1, size)!!)) {
                assertEquals(size, shown.width)
                val drawn = shown.getPixel(size / 4, size / 2)
                assertTrue(Integer.toHexString(drawn), Color.red(drawn) > 230 && Color.green(drawn) < 25)
                val seeThrough = shown.getPixel(size * 3 / 4, size / 2)
                assertTrue(Integer.toHexString(seeThrough), listOf(Color.alpha(seeThrough), Color.red(seeThrough), Color.green(seeThrough), Color.blue(seeThrough)).all { it > 245 })
            }
        }
    }
}

/** Every song holds [bytes] as its picture. */
@Implements(MediaMetadataRetriever::class)
class SongWithPicture {
    @Suppress("UNUSED_PARAMETER")
    @Implementation
    fun setDataSource(context: Context, uri: Uri) = Unit

    @Implementation
    fun getEmbeddedPicture(): ByteArray? = bytes

    @Implementation
    fun release() = Unit

    companion object {
        var bytes: ByteArray? = null
    }
}
