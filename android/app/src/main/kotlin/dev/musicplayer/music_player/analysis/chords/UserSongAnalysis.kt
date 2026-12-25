package dev.musicplayer.music_player.analysis.chords

import android.util.Log
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsRepository
import dev.musicplayer.music_player.songwrite.SongsBeingWritten
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.concurrent.TimeUnit
import java.util.concurrent.locks.ReentrantLock

/** One song's chords at a time. */
class ChordTurn {
    private val lock = ReentrantLock()

    /** Waits for the turn, then does [work]. [isCancelled] ends the wait with a [CancellationException]. */
    fun <T> take(isCancelled: () -> Boolean, work: () -> T): T {
        while (!lock.tryLock(ASK_AGAIN_MS, TimeUnit.MILLISECONDS)) {
            if (isCancelled()) throw CancellationException("Cancelled")
        }
        try {
            return work()
        } finally {
            lock.unlock()
        }
    }

    private companion object {
        const val ASK_AGAIN_MS = 200L
    }
}

typealias AnalyseChords = (uri: String, model: ChordModel, unfinished: UnfinishedSong, onProgress: (Double) -> Unit, isCancelled: () -> Boolean) -> SongChords

/** The same, but a song whose file is being written over waits for the end of that write first. */
fun AnalyseChords.afterWrites(beingWritten: SongsBeingWritten = SongsBeingWritten.inThisProcess): AnalyseChords =
    { uri, model, unfinished, onProgress, isCancelled ->
        mediaStoreIdOf(uri)?.let { beingWritten.waitFor(it, isCancelled) }
        this(uri, model, unfinished, onProgress, isCancelled)
    }

/**
 * The analysis of a song the user opened, next to the run over all songs ([library]): it goes on from what that run
 * already knows about the song, and the run then does not do the song again.
 */
class UserSongAnalysis(
    private val turn: ChordTurn,
    private val library: () -> LibraryChordsRepository,
    private val analyseChords: AnalyseChords,
) {
    fun analyse(request: ChordRequest, unfinished: UnfinishedSong, onProgress: (Double) -> Unit, isCancelled: () -> Boolean): SongChords =
        turn.take(isCancelled) {
            val mediaStoreId = request.mediaStoreId
            if (mediaStoreId != null && unfinished.rhythm == null) {
                library().giveUnfinished(mediaStoreId, request.model)?.let { known ->
                    unfinished.rhythm = known.rhythm
                    unfinished.detailed = known.detailed
                    unfinished.songMs = known.songMs
                }
            }
            val chords = analyseChords(request.uri, request.model, unfinished, onProgress, isCancelled)
            if (mediaStoreId != null && !unfinished.isOutdated) {
                try {
                    library().saveOfUser(mediaStoreId, request.model, chords)
                } catch (e: IOException) {
                    Log.w(TAG, "Song $mediaStoreId stays in the run over all songs", e)
                }
            }
            chords
        }

    private companion object {
        const val TAG = "UserSongAnalysis"
    }
}
