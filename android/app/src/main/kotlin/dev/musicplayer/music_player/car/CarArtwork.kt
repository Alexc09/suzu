package dev.musicplayer.music_player.car

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.util.Log
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.playback.CoverVersions
import java.io.FileNotFoundException
import java.io.IOException

/**
 * Covers for the car's browse rows. The car opens artwork through a content URI, not a file path
 * or the song's own audio URI, so this app serves each cover from [CarArtworkProvider] and lets
 * only the car's own app read them ([grantTo]).
 */
object CarArtwork {
    private const val AUTHORITY_SUFFIX = ".carartwork"
    private const val SONG_PATH = "song"
    private const val VERSION_KEY = "v"

    /** Big enough for the car's largest rows; the car scales covers down itself. */
    const val COVER_PX = 480

    fun authority(context: Context) = context.packageName + AUTHORITY_SUFFIX

    /** With the cover's version ([CoverVersions]), so the car loads a changed one again. */
    fun uriOf(authority: String, mediaStoreId: Long): Uri =
        Uri.Builder().scheme("content").authority(authority).appendPath(SONG_PATH).appendPath(mediaStoreId.toString())
            .apply { CoverVersions.inThisProcess.of(mediaStoreId)?.let { appendQueryParameter(VERSION_KEY, it) } }
            .build()

    /** The MediaStore id in a URI made by [uriOf], or null. */
    fun mediaStoreIdOf(uri: Uri): Long? {
        val segments = uri.pathSegments
        if (segments.size != 2 || segments[0] != SONG_PATH) return null
        return segments[1].toLongOrNull()?.takeIf { it > 0 }
    }

    /** Lets [packageName] (a car controller) read every cover URI. */
    fun grantTo(context: Context, packageName: String) {
        val songs = Uri.Builder().scheme("content").authority(authority(context)).appendPath(SONG_PATH).build()
        context.grantUriPermission(
            packageName,
            songs,
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PREFIX_URI_PERMISSION,
        )
    }
}

/** Serves [CarArtwork] URIs as JPEG. Not exported: only apps given a grant can read it. */
class CarArtworkProvider : ContentProvider() {
    private val artworkLoader by lazy { ArtworkLoader(requireNotNull(context)) }

    override fun onCreate(): Boolean = true

    override fun getType(uri: Uri): String = JPEG

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        if (mode != "r") throw SecurityException("Covers are read-only")
        val mediaStoreId = CarArtwork.mediaStoreIdOf(uri) ?: throw FileNotFoundException("Not a cover URI: $uri")
        val jpeg = ArtworkLoader.orNoneIfTooBig { artworkLoader.load(mediaStoreId, CarArtwork.COVER_PX) }
            ?: throw FileNotFoundException("Song $mediaStoreId has no cover")
        val (reader, writer) = ParcelFileDescriptor.createPipe()
        // A pipe holds about 64 KB, so the writing runs apart from the caller that reads it.
        Thread {
            try {
                ParcelFileDescriptor.AutoCloseOutputStream(writer).use { it.write(jpeg) }
            } catch (e: IOException) {
                // The car closed the pipe early (it scrolled away); nothing to clean up.
                Log.d(TAG, "Cover of $mediaStoreId not fully sent: ${e.message}")
            }
        }.start()
        return reader
    }

    override fun query(uri: Uri, projection: Array<out String>?, selection: String?, selectionArgs: Array<out String>?, sortOrder: String?): Cursor? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri = throw UnsupportedOperationException("Covers are read-only")

    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException("Covers are read-only")

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException("Covers are read-only")

    private companion object {
        const val TAG = "CarArtworkProvider"
        const val JPEG = "image/jpeg"
    }
}
