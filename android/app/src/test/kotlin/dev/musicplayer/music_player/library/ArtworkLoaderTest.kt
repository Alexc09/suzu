package dev.musicplayer.music_player.library

import android.app.Application
import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.ParcelFileDescriptor
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer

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

    @Test
    fun aFlacFileShowsItsFrontCoverNotItsLastPicture() {
        val file = File.createTempFile("song", ".flac").apply { deleteOnExit() }
        fun write(vararg pictures: Pair<Int, Int>) {
            val blocks = listOf(0 to ByteArray(34)) + pictures.map { (type, colour) -> 6 to flacPicture(type, imageOf(colour)) }
            file.writeBytes("fLaC".toByteArray() + blocks.withIndex().map { (at, block) -> flacBlock(block.first, block.second, isLast = at == blocks.lastIndex) }.reduce(ByteArray::plus))
        }
        SongWithPicture.bytes = imageOf(Color.GREEN) // What Android's own reader gives.
        SongWithPicture.mimeType = "audio/flac"
        SongFiles.file = file
        Robolectric.setupContentProvider(SongFiles::class.java, "media")

        write(3 to Color.RED, 4 to Color.GREEN)
        assertShows(Color.RED)
        write(4 to Color.GREEN, 0 to Color.BLUE, 3 to Color.RED)
        assertShows(Color.RED)
        write(4 to Color.BLUE, 5 to Color.GREEN)
        assertShows(Color.GREEN) // No front cover: as before.
        write(3 to Color.GREEN)
        assertShows(Color.GREEN)
        write(3 to Color.RED, 4 to Color.GREEN)
        file.writeBytes(file.readBytes().copyOf(60)) // Cut off in its first picture.
        assertShows(Color.GREEN)

        write(3 to Color.RED, 4 to Color.GREEN)
        SongWithPicture.mimeType = "audio/mpeg"
        assertShows(Color.GREEN)
    }

    private fun assertShows(colour: Int) {
        val shown = loader.loadBitmap(1, 8)!!.getPixel(4, 4)
        assertEquals(Integer.toHexString(colour), Integer.toHexString(shown))
    }

    private fun imageOf(colour: Int): ByteArray {
        val picture = Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888).apply { eraseColor(colour) }
        return ByteArrayOutputStream().also { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
    }

    private fun flacPicture(type: Int, image: ByteArray): ByteArray {
        val kind = "image/png".toByteArray()
        val description = "Cover – é".toByteArray()
        return ByteBuffer.allocate(32 + kind.size + description.size + image.size)
            .putInt(type).putInt(kind.size).put(kind).putInt(description.size).put(description)
            .putInt(8).putInt(8).putInt(32).putInt(0).putInt(image.size).put(image).array()
    }

    private fun flacBlock(type: Int, content: ByteArray, isLast: Boolean): ByteArray =
        ByteBuffer.allocate(4 + content.size)
            .putInt(((if (isLast) 0x80 or type else type) shl 24) or content.size).put(content).array()
}

/** Opens [file] for every song. */
class SongFiles : ContentProvider() {
    override fun onCreate() = true
    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor =
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
    override fun query(uri: Uri, projection: Array<String>?, selection: String?, selectionArgs: Array<String>?, sortOrder: String?): Cursor? = null
    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<String>?) = 0

    companion object {
        lateinit var file: File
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
    fun extractMetadata(key: Int): String? = mimeType.takeIf { key == MediaMetadataRetriever.METADATA_KEY_MIMETYPE }

    @Implementation
    fun release() = Unit

    companion object {
        var bytes: ByteArray? = null
        var mimeType: String? = null
    }
}
