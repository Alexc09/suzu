package dev.musicplayer.music_player.tageditor

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import kotlin.coroutines.resume

/**
 * "Choose an image…" in the tag editor: Android's photo picker (ACTION_PICK_IMAGES where the
 * phone has it, else the system image chooser), then the picked image as a front cover. JPEG
 * and PNG up to [CoverImageRules.MAX_SIDE_PX] are kept byte for byte; anything else (HEIC,
 * WebP, a large photo) is scaled down and saved as JPEG, which every format (MP4 `covr` too)
 * can hold. The activity forwards onActivityResult here.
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
        val bytes = resolver.openInputStream(uri)?.use { it.readBytes() } ?: return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        val mimeType = bounds.outMimeType ?: resolver.getType(uri) ?: return null
        if (CoverImageRules.isKeptAsIs(mimeType, bounds.outWidth, bounds.outHeight)) {
            return CoverPicture(bytes, mimeType)
        }
        val options = BitmapFactory.Options().apply {
            inSampleSize = CoverImageRules.sampleSize(bounds.outWidth, bounds.outHeight)
        }
        val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options) ?: return null
        val (width, height) = CoverImageRules.scaledSize(decoded.width, decoded.height)
        val scaled = Bitmap.createScaledBitmap(decoded, width, height, true)
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, CoverImageRules.JPEG_QUALITY, out)
        return CoverPicture(out.toByteArray(), "image/jpeg")
    }

    private companion object {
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
    private val KEPT_TYPES = setOf("image/jpeg", "image/png")

    fun isKeptAsIs(mimeType: String, width: Int, height: Int): Boolean =
        mimeType in KEPT_TYPES && maxOf(width, height) <= MAX_SIDE_PX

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
