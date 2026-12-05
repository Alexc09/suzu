package dev.musicplayer.music_player.lyrics

import android.content.Context
import android.net.Uri
import android.util.Log
import androidx.media3.common.MediaItem
import androidx.media3.common.Metadata
import androidx.media3.inspector.MetadataRetriever
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.guava.await
import kotlinx.coroutines.withTimeoutOrNull

/** Reads the lyrics inside a song file's tags. */
fun interface EmbeddedLyricsReader {
    /** The song's tag lyrics; [EmbeddedLyrics.NONE] when it has none or cannot be read. */
    suspend fun read(songUri: Uri): EmbeddedLyrics
}

/**
 * Reads tags with Media3's [MetadataRetriever]: the same extractors that play the song, without
 * decoding any audio.
 */
class Media3EmbeddedLyricsReader(private val context: Context) : EmbeddedLyricsReader {
    override suspend fun read(songUri: Uri): EmbeddedLyrics =
        try {
            val entries = withTimeoutOrNull(READ_TIMEOUT_MS) { tagEntriesOf(songUri) }
            if (entries == null) Log.i(TAG, "Reading the tags timed out")
            EmbeddedLyrics.fromTagEntries(entries.orEmpty())
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            // A broken or unreadable file has no lyrics for us; Flutter must not see an error.
            Log.i(TAG, "Could not read the tags: ${e.javaClass.simpleName}")
            EmbeddedLyrics.NONE
        }

    private suspend fun tagEntriesOf(songUri: Uri): List<Metadata.Entry> =
        MetadataRetriever.Builder(context, MediaItem.fromUri(songUri)).build().use { retriever ->
            val trackGroups = retriever.retrieveTrackGroups().await()
            buildList {
                for (group in 0 until trackGroups.length) {
                    val tracks = trackGroups.get(group)
                    for (track in 0 until tracks.length) {
                        val metadata = tracks.getFormat(track).metadata ?: continue
                        for (entry in 0 until metadata.length()) add(metadata.get(entry))
                    }
                }
            }
        }

    private companion object {
        const val TAG = "EmbeddedLyrics"

        // Reading the tags of a file on the phone takes well under a second; this only stops a
        // stuck read from holding the lyrics screen.
        const val READ_TIMEOUT_MS = 10_000L
    }
}
