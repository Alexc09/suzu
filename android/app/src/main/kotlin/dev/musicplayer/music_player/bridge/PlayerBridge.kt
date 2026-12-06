package dev.musicplayer.music_player.bridge

import android.content.ComponentName
import android.content.Context
import android.util.Log
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackFailures
import dev.musicplayer.music_player.playback.PlayHistoryInbox
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.SleepControlsLink
import dev.musicplayer.music_player.playback.SpeedAndPitch
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.guava.await
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Flutter's player commands, sent to [PlaybackService] through a MediaController, and player
 * state sent back through [PlayerEvents]. Runs on the main thread (Pigeon's Dispatchers.Main).
 */
class PlayerBridge(
    context: Context,
    private val events: PlayerEvents,
) : PlayerHostApi, QueueEditHostApi {
    private val scope: CoroutineScope = MainScope()
    private val controllerFuture = MediaController.Builder(
        context,
        SessionToken(context, ComponentName(context, PlaybackService::class.java)),
    ).buildAsync()
    private var positionTicks: Job? = null
    private val unknownArtist = context.getString(R.string.unknown_artist)
    private val playInbox = PlayHistoryInbox.inThisProcess(context)

    /** The service records plays; this only tells Flutter that one is waiting. */
    private val playRecorded = PlayHistoryInbox.Listener { play ->
        send {
            if (play.isCompleted) {
                events.onSongCompleted(play.songId, play.playedMs)
            } else {
                events.onSongSkipped(play.songId, play.playedMs)
            }
        }
    }

    /** The service could not play a song: Flutter says so in plain words. */
    private val songFailed = PlaybackFailures.Listener { failure ->
        send { events.onSongFailed(failure.songId, failure.isSkipped) }
    }

    private val listener = object : Player.Listener {
        override fun onEvents(player: Player, changes: Player.Events) = pushState(player)

        override fun onIsPlayingChanged(isPlaying: Boolean) {
            if (isPlaying) startPositionTicks() else stopPositionTicks()
        }
    }

    init {
        playInbox.addListener(playRecorded)
        PlaybackFailures.inThisProcess.addListener(songFailed)
        scope.launch {
            val player = controller()
            player.addListener(listener)
            if (player.isPlaying) startPositionTicks()
            pushState(player)
        }
    }

    override suspend fun setQueue(
        items: List<QueueItem>,
        startIndex: Long,
        startPositionMs: Long,
        playWhenReady: Boolean,
    ) {
        val player = controller()
        if (items.isEmpty()) {
            player.clearMediaItems()
            player.stop()
            return
        }
        require(startIndex in items.indices.first.toLong()..items.indices.last.toLong()) {
            "startIndex $startIndex is outside the queue of ${items.size} songs"
        }
        player.setMediaItems(toKnownMediaItems(items), startIndex.toInt(), startPositionMs)
        player.playWhenReady = playWhenReady
        player.prepare()
    }

    override suspend fun play() {
        val player = controller()
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
        player.play()
    }

    override suspend fun pause() = controller().pause()

    override suspend fun seekTo(positionMs: Long) = controller().seekTo(positionMs)

    override suspend fun skipToNext() = controller().seekToNextMediaItem()

    /** Restarts the song when more than 3 s in, like the notification's previous button. */
    override suspend fun skipToPrevious() = controller().seekToPrevious()

    override suspend fun skipToIndex(index: Long) {
        val player = controller()
        requireQueueIndex(player, index)
        player.seekTo(index.toInt(), 0L)
    }

    override suspend fun insertNext(items: List<QueueItem>) {
        val player = controller()
        val insertAt = if (player.mediaItemCount == 0) 0 else player.currentMediaItemIndex + 1
        player.addMediaItems(insertAt, toKnownMediaItems(items))
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
    }

    override suspend fun append(items: List<QueueItem>) {
        val player = controller()
        player.addMediaItems(toKnownMediaItems(items))
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
    }

    override suspend fun moveItem(from: Long, to: Long) {
        val player = controller()
        requireQueueIndex(player, from)
        requireQueueIndex(player, to)
        player.moveMediaItem(from.toInt(), to.toInt())
    }

    override suspend fun removeItem(index: Long) {
        val player = controller()
        requireQueueIndex(player, index)
        player.removeMediaItem(index.toInt())
    }

    override suspend fun replaceUpcoming(fromIndex: Long, items: List<QueueItem>) {
        val player = controller()
        UpcomingQueue.replace(player, fromIndex, toKnownMediaItems(items))
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
    }

    override suspend fun replaceRange(fromIndex: Long, toIndex: Long, items: List<QueueItem>) {
        val player = controller()
        QueueRange.replace(player, fromIndex, toIndex, toKnownMediaItems(items))
    }

    override suspend fun setRepeatMode(mode: RepeatMode) {
        controller().repeatMode = QueueItemMapping.toMedia3RepeatMode(mode)
    }

    override suspend fun getState(): PlayerState = QueueItemMapping.toPlayerState(controller())

    /** ExoPlayer keeps playback parameters across songs, so one call covers the session. */
    override suspend fun setSpeedAndPitch(speed: Double, pitchSemitones: Long) {
        controller().playbackParameters = SpeedAndPitch.toPlaybackParameters(speed, pitchSemitones)
    }

    /** The service's fader does it; with no service linked yet, a plain pause is the fallback. */
    override suspend fun fadeOutAndPause(fadeMs: Long) {
        val player = controller()
        val sleep = SleepControlsLink.inThisProcess
        if (sleep.isLinked) sleep.fadeOutAndPause(fadeMs) else player.pause()
    }

    override suspend fun setPauseAtEndOfSong(isOn: Boolean) {
        controller()
        SleepControlsLink.inThisProcess.setPauseAtEndOfSong(isOn)
    }

    override suspend fun takeFinishedPlays(maxCount: Long): List<FinishedPlay> {
        require(maxCount > 0) { "maxCount must be positive, not $maxCount" }
        return withContext(Dispatchers.IO) {
            playInbox.waiting(maxCount.toInt()).map { play ->
                FinishedPlay(play.key, play.songId, play.startedAtMs, play.playedMs, play.isCompleted)
            }
        }
    }

    override suspend fun confirmFinishedPlays(playKeys: List<String>) =
        withContext(Dispatchers.IO) { playInbox.confirm(playKeys) }

    fun release() {
        playInbox.removeListener(playRecorded)
        PlaybackFailures.inThisProcess.removeListener(songFailed)
        stopPositionTicks()
        if (controllerFuture.isDone && !controllerFuture.isCancelled) {
            controllerFuture.get().removeListener(listener)
        }
        MediaController.releaseFuture(controllerFuture)
        scope.cancel()
    }

    private suspend fun controller(): MediaController = controllerFuture.await()

    private fun startPositionTicks() {
        if (positionTicks?.isActive == true) return
        positionTicks = scope.launch {
            while (isActive) {
                delay(POSITION_TICK_MS)
                pushState(controller())
            }
        }
    }

    private fun stopPositionTicks() {
        positionTicks?.cancel()
        positionTicks = null
    }

    private fun pushState(player: Player) {
        val state = QueueItemMapping.toPlayerState(player)
        send { events.onStateChanged(state) }
    }

    private fun send(call: suspend () -> Unit) {
        scope.launch {
            try {
                call()
            } catch (e: BridgeError) {
                // No Dart listener (the screen is closing or not set up yet). The next change
                // or tick sends the full state again, so this event is safe to drop.
                Log.w(TAG, "Player event not delivered: ${e.message}")
            }
        }
    }

    /** The session plays only songs it knows (see [KnownSongs]), so register each one first. */
    private fun toKnownMediaItems(items: List<QueueItem>): List<MediaItem> =
        items.map { item ->
            KnownSongs.inThisProcess.remember(item.songId, item.mediaStoreId)
            QueueItemMapping.toMediaItem(item, unknownArtist)
        }

    private fun requireQueueIndex(player: Player, index: Long) {
        require(index in 0 until player.mediaItemCount) {
            "Index $index is outside the queue of ${player.mediaItemCount} songs"
        }
    }

    private companion object {
        const val TAG = "PlayerBridge"

        /** docs/architecture.md: state is sent every 500 ms while playing. */
        const val POSITION_TICK_MS = 500L
    }
}
