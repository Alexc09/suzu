package dev.musicplayer.music_player.lyrics

import android.net.Uri
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.withContext

/** What the phone holds for one song, raw: the `.lrc` file's text and the tag lyrics. */
data class SongLyrics(val lrcFileText: String?, val embedded: EmbeddedLyrics)

/**
 * Reads a song's lyrics from the phone: the `.lrc` file next to it (the first [lrcSources] entry
 * that finds it) and the lyrics in its tags. Never uses the network.
 */
class SongLyricsReader(
    private val embeddedReader: EmbeddedLyricsReader,
    private val lrcSources: List<LrcFileSource>,
    private val fileDispatcher: CoroutineDispatcher,
) {
    suspend fun read(songUri: Uri, songPath: String): SongLyrics {
        val lrcText = withContext(fileDispatcher) {
            SongFileLocation.fromPath(songPath)?.let { song ->
                lrcSources.firstNotNullOfOrNull { it.readLrcText(song, songPath) }
            }
        }
        return SongLyrics(lrcText, embeddedReader.read(songUri))
    }
}
