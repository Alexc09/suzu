package dev.musicplayer.music_player.library

import android.content.ContentResolver
import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Log
import android.util.Size
import dev.musicplayer.music_player.openfile.OpenedFiles
import java.io.ByteArrayOutputStream
import java.io.FileInputStream
import java.io.IOException

/**
 * Loads a song's cover: the picture embedded in the file first, then the album art MediaStore
 * knows. Scaled so the longer side is at most sizePx, returned as JPEG bytes. Blocking. A file opened
 * from another app has no MediaStore id: its song id (below zero, OpenedFiles) stands in for one.
 */
class ArtworkLoader(private val context: Context) {

    fun load(mediaStoreId: Long, sizePx: Int): ByteArray? = loadBitmap(mediaStoreId, sizePx)?.let(::toJpeg)

    /** The same cover as [load], as a bitmap (for the media notification). */
    fun loadBitmap(mediaStoreId: Long, sizePx: Int): Bitmap? {
        require(sizePx > 0) { "Artwork size must be positive, got $sizePx" }
        if (OpenedFiles.isOpenedFile(mediaStoreId)) {
            return OpenedFiles.inThisProcess(context).uriOf(mediaStoreId)?.let { embeddedPicture(it, sizePx) }
        }
        val songUri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
        return embeddedPicture(songUri, sizePx) ?: albumArt(mediaStoreId, sizePx)
    }

    private fun embeddedPicture(songUri: Uri, sizePx: Int): Bitmap? {
        val retriever = MediaMetadataRetriever()
        val pictureBytes = try {
            retriever.setDataSource(context, songUri)
            val isFlac = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE) == FLAC
            (if (isFlac) flacFrontCover(songUri) else null) ?: retriever.embeddedPicture
        } catch (e: RuntimeException) {
            // The file is gone, unreadable or no sound file at all: it has no embedded picture.
            null
        } finally {
            retriever.release()
        }
        return pictureBytes?.let { decodeScaled(it, sizePx) }
    }

    private fun flacFrontCover(songUri: Uri): ByteArray? = try {
        context.contentResolver.openFileDescriptor(songUri, "r")?.use { file ->
            FileInputStream(file.fileDescriptor).channel.use(FlacFrontCover::find)
        }
    } catch (_: IOException) {
        null
    }

    private fun albumArt(mediaStoreId: Long, sizePx: Int): Bitmap? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val albumId = albumIdOf(mediaStoreId) ?: return null
        val albumUri = ContentUris.withAppendedId(MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI, albumId)
        return try {
            val thumbnail = context.contentResolver.loadThumbnail(albumUri, Size(sizePx, sizePx), null)
            scaleDown(thumbnail, sizePx)
        } catch (e: IOException) {
            // MediaStore throws when the album has no art; that is the normal "no cover" case.
            null
        }
    }

    private fun albumIdOf(mediaStoreId: Long): Long? {
        val cursor = context.contentResolver.query(
            ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId),
            arrayOf(MediaStore.Audio.Media.ALBUM_ID),
            null,
            null,
            null,
        ) ?: return null
        return cursor.use { if (it.moveToFirst()) it.getLong(0) else null }
    }

    private fun decodeScaled(pictureBytes: ByteArray, sizePx: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(pictureBytes, 0, pictureBytes.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        val options = BitmapFactory.Options().apply {
            inSampleSize = ArtworkScaling.sampleSize(bounds.outWidth, bounds.outHeight, sizePx)
        }
        val decoded = BitmapFactory.decodeByteArray(pictureBytes, 0, pictureBytes.size, options)
            ?: return null
        return scaleDown(decoded, sizePx).onWhite()
    }

    private fun scaleDown(bitmap: Bitmap, sizePx: Int): Bitmap {
        val target = ArtworkScaling.fitInside(bitmap.width, bitmap.height, sizePx)
        if (target.width == bitmap.width && target.height == bitmap.height) return bitmap
        return Bitmap.createScaledBitmap(bitmap, target.width, target.height, true)
    }

    private fun toJpeg(bitmap: Bitmap): ByteArray =
        ByteArrayOutputStream().use { stream ->
            bitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, stream)
            stream.toByteArray()
        }

    companion object {
        private const val TAG = "ArtworkLoader"
        private const val JPEG_QUALITY = 90
        private const val FLAC = "audio/flac"

        /**
         * For threads whose errors end the app: a picture too big for the memory is no cover there. A song file
         * from somebody else must not end Suzu.
         */
        fun <T> orNoneIfTooBig(load: () -> T?): T? = try {
            load()
        } catch (e: OutOfMemoryError) {
            Log.w(TAG, "A cover is too big", e)
            null
        }
    }
}

/** Pure size maths for artwork, kept apart so it can be unit tested without Android. */
object ArtworkScaling {
    data class PixelSize(val width: Int, val height: Int)

    /**
     * Largest power of two that keeps the longer side at or above maxSidePx after decoding. So the
     * decoded picture is never longer than twice maxSidePx, however long and narrow it is.
     */
    fun sampleSize(width: Int, height: Int, maxSidePx: Int): Int {
        var sample = 1
        while (maxOf(width, height) / (sample * 2) >= maxSidePx) sample *= 2
        return sample
    }

    /** Scales down (never up) so the longer side is at most maxSidePx, keeping the shape. */
    fun fitInside(width: Int, height: Int, maxSidePx: Int): PixelSize {
        val longerSide = maxOf(width, height)
        if (longerSide <= maxSidePx) return PixelSize(width, height)
        val scale = maxSidePx.toDouble() / longerSide
        return PixelSize(
            maxOf(1, Math.round(width * scale).toInt()),
            maxOf(1, Math.round(height * scale).toInt()),
        )
    }
}
