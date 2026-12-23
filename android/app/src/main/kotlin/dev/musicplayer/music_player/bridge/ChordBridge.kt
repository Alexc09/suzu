package dev.musicplayer.music_player.bridge

import android.util.Log
import dev.musicplayer.music_player.analysis.chords.ChordEvent
import dev.musicplayer.music_player.analysis.chords.ChordFailure
import dev.musicplayer.music_player.analysis.chords.ChordJobs
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordRequest
import dev.musicplayer.music_player.analysis.chords.SongChords
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Flutter's way to [ChordJobs]. The jobs go on when this bridge is closed with its screen. Until Flutter has said that
 * it listens ([startEvents]) nothing is sent: a message sent earlier would be lost.
 */
class ChordBridge(private val jobs: ChordJobs, private val events: ChordEvents) : ChordHostApi {
    private val scope: CoroutineScope = MainScope()
    private val listener: (ChordEvent) -> Unit = ::sendOrGiveBack

    override fun startEvents() {
        jobs.listener = listener
    }

    private fun sendOrGiveBack(event: ChordEvent) {
        var isTaken = false
        scope.launch {
            try {
                send(event)
                isTaken = true
            } catch (e: BridgeError) {
                Log.w(TAG, "Chord event not delivered: ${e.message}")
            }
        }.invokeOnCompletion {
            // Also when [close] came before Flutter had answered.
            if (!isTaken && event is ChordEvent.Finished) jobs.giveBack(event, listener)
        }
    }

    override fun analyse(songId: Long, uri: String, title: String, model: ChordModelChoice) = jobs.add(
        ChordRequest(songId, uri, model.toAnalysis(), title),
    )

    override fun cancel(songId: Long) = jobs.cancel(songId)

    fun close() {
        // A new screen's bridge may already listen.
        if (jobs.listener === listener) jobs.listener = null
        scope.cancel()
    }

    private suspend fun send(event: ChordEvent) {
        val id = event.request.songId
        val model = event.request.model.toBridge()
        when (event) {
            is ChordEvent.Progress -> events.onProgress(id, model, event.done)
            is ChordEvent.Finished -> events.onFinished(id, model, event.chords.toBridge())
            is ChordEvent.Failed -> events.onFailed(id, model, event.failure.toBridge())
        }
    }

    private fun ChordFailure.toBridge() = when (this) {
        ChordFailure.MODEL_MISSING -> ChordFailureReason.MODEL_MISSING
        ChordFailure.UNREADABLE_SONG -> ChordFailureReason.UNREADABLE_SONG
        ChordFailure.NOT_ENOUGH_MEMORY -> ChordFailureReason.NOT_ENOUGH_MEMORY
        ChordFailure.OTHER -> ChordFailureReason.OTHER
    }

    private companion object {
        const val TAG = "ChordBridge"
    }
}

internal fun ChordModelChoice.toAnalysis() = if (this == ChordModelChoice.FAST) ChordModel.FAST else ChordModel.DETAILED

internal fun ChordModel.toBridge() = if (this == ChordModel.FAST) ChordModelChoice.FAST else ChordModelChoice.DETAILED

internal fun SongChords.toBridge() = SongChordsData(
    chords.map { ChordData(it.startMs, it.endMs, it.root?.toLong(), it.quality, it.bass?.toLong()) },
    beatsMs,
    keyPitchClass?.toLong(),
    isMinorKey,
)
