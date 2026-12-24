package dev.musicplayer.music_player.tageditor

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Log
import dev.musicplayer.music_player.library.onWhite
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import kotlin.coroutines.resume

/**
 * "Choose an image…" in the tag editor: Android's photo picker (ACTION_PICK_IMAGES where the
 * phone has it, else the system image chooser), then the picked image as a front cover. JPEG
 * and PNG up to [CoverImageRules.MAX_SIDE_PX] are kept byte for byte; anything else (HEIC,
 * WebP, a large photo, one stored on its side) is scaled down, turned as its Exif orientation says
 * and saved as JPEG, which every format (MP4 `covr` too) can hold.
 * A file above [CoverImageRules.MAX_FILE_BYTES] counts as no picture. The activity forwards onActivityResult here.
 */
class CoverPicker(private val activity: Activity) {
    private var pendingPick: CancellableContinuation<Uri?>? = null

    suspend fun pick(): CoverPicture? {
        if (pendingPick != null) throw PickerBusyException()
        val uri = suspendCancellableCoroutine<Uri?> { continuation ->
            pendingPick = continuation
            continuation.invokeOnCancellation { pendingPick = null }
            activity.startActivityForResult(pickIntent(), REQUEST_CODE)
        } ?: return null
        return withContext(Dispatchers.IO) { read(uri) }
    }

    /** Returns true when the result belonged to this class. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val pick = pendingPick ?: return true
        pendingPick = null
        pick.resume(if (resultCode == Activity.RESULT_OK) data?.data else null)
        return true
    }

    private fun pickIntent(): Intent =
        if (hasPhotoPicker()) {
            Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*")
        } else {
            Intent(Intent.ACTION_GET_CONTENT).setType("image/*").addCategory(Intent.CATEGORY_OPENABLE)
        }

    private fun hasPhotoPicker(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU ||
            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2)

    private fun read(uri: Uri): CoverPicture? {
        val resolver = activity.contentResolver
        if ((sizeOf(uri) ?: 0L) > CoverImageRules.MAX_FILE_BYTES) return null
        val bytes = resolver.openInputStream(uri)?.use(::readUpToLimit) ?: return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        val mimeType = bounds.outMimeType ?: resolver.getType(uri) ?: return null
        val turn = CoverImageRules.turnOf(orientationOf(bytes))
        if (turn == null && CoverImageRules.isKeptAsIs(mimeType, bounds.outWidth, bounds.outHeight)) {
            return CoverPicture(bytes, mimeType)
        }
        val options = BitmapFactory.Options().apply {
            inSampleSize = CoverImageRules.sampleSize(bounds.outWidth, bounds.outHeight)
        }
        val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options) ?: return null
        val (width, height) = CoverImageRules.scaledSize(decoded.width, decoded.height)
        val scaled = Bitmap.createScaledBitmap(decoded, width, height, true)
        val upright = if (turn == null) scaled else Bitmap.createBitmap(scaled, 0, 0, width, height, turn, true)
        val out = ByteArrayOutputStream()
        upright.onWhite().compress(Bitmap.CompressFormat.JPEG, CoverImageRules.JPEG_QUALITY, out)
        return CoverPicture(out.toByteArray(), "image/jpeg")
    }

    /** What the picture's app says its size is; null when it does not say. */
    private fun sizeOf(uri: Uri): Long? = try {
        activity.contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use {
            val column = it.getColumnIndex(OpenableColumns.SIZE)
            if (column < 0 || !it.moveToFirst() || it.isNull(column)) null else it.getLong(column)
        }
    } catch (e: RuntimeException) {
        // Any app may answer here, and its own errors come through. Reading stops at the limit anyway.
        Log.w(TAG, "The size of the picked picture is not known", e)
        null
    }

    /** All of [input], or null when it is longer than [CoverImageRules.MAX_FILE_BYTES]. */
    private fun readUpToLimit(input: InputStream): ByteArray? {
        val bytes = ByteArrayOutputStream()
        val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
        while (true) {
            val count = input.read(buffer)
            if (count < 0) return bytes.toByteArray()
            if (bytes.size() + count > CoverImageRules.MAX_FILE_BYTES) return null
            bytes.write(buffer, 0, count)
        }
    }

    /** BitmapFactory gives the picture as it is stored, whatever this says. */
    private fun orientationOf(bytes: ByteArray): Int = try {
        ExifInterface(bytes.inputStream())
            .getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
    } catch (e: IOException) {
        ExifInterface.ORIENTATION_NORMAL // No Exif in this kind of image.
    }

    private companion object {
        const val TAG = "CoverPicker"

        // After AudioPermission (4101), ExportFolderPicker (4102), LyricsFolderPicker (4103),
        // TagWriteAccess (4104) and the trash prompt (4105).
        const val REQUEST_CODE = 4106
    }
}

/** How a picked image becomes a cover: which images stay as they are, and the scaled size. */
object CoverImageRules {
    /** Covers bigger than this are scaled down: enough for any screen, small inside each file. */
    const val MAX_SIDE_PX = 1200
    const val JPEG_QUALITY = 90

    /** Far above any photo; the whole file is held in memory while it is read. */
    const val MAX_FILE_BYTES = 40L * 1024 * 1024
    private val KEPT_TYPES = setOf("image/jpeg", "image/png")

    fun isKeptAsIs(mimeType: String, width: Int, height: Int): Boolean =
        mimeType in KEPT_TYPES && maxOf(width, height) <= MAX_SIDE_PX

    /** How to turn and mirror a picture stored with this Exif [orientation]; null when it is upright. */
    fun turnOf(orientation: Int): Matrix? {
        val (degrees, isMirrored) = when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> 0f to true
            ExifInterface.ORIENTATION_ROTATE_180 -> 180f to false
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> 180f to true
            ExifInterface.ORIENTATION_TRANSPOSE -> 90f to true
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f to false
            ExifInterface.ORIENTATION_TRANSVERSE -> 270f to true
            ExifInterface.ORIENTATION_ROTATE_270 -> 270f to false
            else -> return null
        }
        return Matrix().apply {
            setRotate(degrees)
            if (isMirrored) postScale(-1f, 1f)
        }
    }

    /** The largest power of two that still decodes at least [MAX_SIDE_PX] on the long side. */
    fun sampleSize(width: Int, height: Int): Int {
        var size = 1
        while (maxOf(width, height) / (size * 2) >= MAX_SIDE_PX) size *= 2
        return size
    }

    /** [width]×[height] scaled so the long side is at most [MAX_SIDE_PX], keeping the shape. */
    fun scaledSize(width: Int, height: Int): Pair<Int, Int> {
        val longSide = maxOf(width, height)
        if (longSide <= MAX_SIDE_PX) return width to height
        val scale = MAX_SIDE_PX.toDouble() / longSide
        return maxOf(1, Math.round(width * scale).toInt()) to maxOf(1, Math.round(height * scale).toInt())
    }
}
