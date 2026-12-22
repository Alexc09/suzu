package dev.musicplayer.music_player.sound

import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.inspector.MetadataRetriever
import java.io.IOException
import kotlinx.coroutines.guava.await
import kotlinx.coroutines.withTimeoutOrNull

/** Reads the ReplayGain track gain of a song that need not be playing. */
fun interface ReplayGainReader {
    /** The gain in dB, or null when the file has no such tag. Throws when the file can't be read. */
    suspend fun trackGainDb(mediaStoreId: Long): Double?
}

/**
 * Reads the tag with Media3's [MetadataRetriever]: the same extractors and the same
 * [ReplayGainTags] as during playback, without decoding any audio.
 */
@OptIn(UnstableApi::class)
class Media3ReplayGainReader(private val context: Context) : ReplayGainReader {
    override suspend fun trackGainDb(mediaStoreId: Long): Double? =
        trackGainDb(ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId))

    internal suspend fun trackGainDb(songUri: Uri): Double? {
        val trackGroups = MetadataRetriever.Builder(context, MediaItem.fromUri(songUri)).build().use { retriever ->
            withTimeoutOrNull(READ_TIMEOUT_MS) { retriever.retrieveTrackGroups().await() }
        } ?: throw IOException("Reading the tags timed out")
        val audio = (0 until trackGroups.length).map(trackGroups::get).firstOrNull { it.type == C.TRACK_TYPE_AUDIO }
            ?: throw IOException("The file has no audio track")
        return ReplayGainTags.trackGainDb(audio.getFormat(0).metadata)
    }

    private companion object {
        /** Tags take well under a second to read; this only ends a stuck read. */
        const val READ_TIMEOUT_MS = 10_000L
    }
}
