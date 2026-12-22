package dev.musicplayer.music_player.playback

import android.content.ContentUris
import android.graphics.Bitmap
import android.net.Uri
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.media3.common.util.BitmapLoader
import androidx.media3.common.util.UnstableApi
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.ListeningExecutorService
import dev.musicplayer.music_player.library.ArtworkLoader

/**
 * The artwork URI of a song is its own MediaStore audio URI. Media3 hands it to the session's
 * [SongArtworkBitmapLoader], which reads the cover from the file (or its album) the same way the
 * app's own screens do. A file opened from another app has its song id (below zero) in that place.
 */
object SongArtwork {
    private const val VERSION_KEY = "v"
    private val songsUri: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

    /** With the cover's version ([CoverVersions]), so a changed cover is loaded again. */
    fun uriOf(mediaStoreId: Long): Uri {
        val address = ContentUris.withAppendedId(songsUri, mediaStoreId)
        val version = CoverVersions.inThisProcess.of(mediaStoreId) ?: return address
        return address.buildUpon().appendQueryParameter(VERSION_KEY, version).build()
    }

    /** The MediaStore id in a URI made by [uriOf], now or before the cover changed; null for any other URI. */
    fun mediaStoreIdOf(artworkUri: Uri): Long? {
        val id = artworkUri.lastPathSegment?.toLongOrNull() ?: return null
        val address = ContentUris.withAppendedId(songsUri, id)
        val version = artworkUri.takeIf(Uri::isHierarchical)?.getQueryParameter(VERSION_KEY)
        val expected = if (version == null) address else address.buildUpon().appendQueryParameter(VERSION_KEY, version).build()
        return id.takeIf { it != 0L && expected == artworkUri }
    }
}

/**
 * Loads covers for the media notification, the lock screen and other controllers. It loads only
 * artwork URIs made by [SongArtwork.uriOf] (from songs this app queued, see
 * PlaybackSessionCallback), so a controller can't make the service open any other URI.
 */
@OptIn(UnstableApi::class)
class SongArtworkBitmapLoader(
    private val loadCover: (mediaStoreId: Long, sizePx: Int) -> Bitmap?,
    private val executor: ListeningExecutorService,
) : BitmapLoader {

    constructor(artworkLoader: ArtworkLoader, executor: ListeningExecutorService) :
        this(artworkLoader::loadBitmap, executor)

    // Artwork bytes from controllers are dropped (PlaybackSessionCallback), so none reach here.
    override fun supportsMimeType(mimeType: String): Boolean = false

    override fun decodeBitmap(data: ByteArray): ListenableFuture<Bitmap> =
        Futures.immediateFailedFuture(UnsupportedOperationException("Only song artwork URIs are loaded"))

    override fun loadBitmap(uri: Uri): ListenableFuture<Bitmap> {
        val mediaStoreId = SongArtwork.mediaStoreIdOf(uri)
            ?: return Futures.immediateFailedFuture(IllegalArgumentException("Not a song artwork URI: $uri"))
        return executor.submit<Bitmap> {
            loadCover(mediaStoreId, NOTIFICATION_ARTWORK_PX)
                ?: throw NoSuchElementException("Song $mediaStoreId has no cover")
        }
    }

    companion object {
        /**
         * Large enough for the Android 13+ media controls, which fill their card with the cover;
         * the system scales bigger bitmaps down to about 320 dp anyway.
         */
        const val NOTIFICATION_ARTWORK_PX = 720
    }
}
