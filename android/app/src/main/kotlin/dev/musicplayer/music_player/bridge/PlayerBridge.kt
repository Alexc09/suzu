package dev.musicplayer.music_player.bridge

import android.content.ComponentName
import android.content.Context
import android.util.Log
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.extras.ColoursFromApp
import dev.musicplayer.music_player.extras.ExtrasColours
import dev.musicplayer.music_player.extras.ExtrasFromApp
import dev.musicplayer.music_player.extras.ExtrasTap
import dev.musicplayer.music_player.extras.ExtrasThemeMode
import dev.musicplayer.music_player.extras.SongColourStyle
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.extras.QueueReplacement
import dev.musicplayer.music_player.extras.QueueReplacements
import dev.musicplayer.music_player.extras.ShuffleState
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.openfile.OpenedFileReader
import dev.musicplayer.music_player.openfile.OpenedFiles
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackFailures
import dev.musicplayer.music_player.playback.PlayHistoryInbox
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.SavedQueueRestoreLink
import dev.musicplayer.music_player.playback.SleepControls
import dev.musicplayer.music_player.playback.SleepControlsLink
import dev.musicplayer.music_player.playback.SleepTimerStatus
import dev.musicplayer.music_player.playback.SpeedAndPitch
import dev.musicplayer.music_player.playback.SpeedAndPitchStore
import dev.musicplayer.music_player.widget.ExtrasColourStore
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
    private val sleepTimerEvents: SleepTimerEvents,
    private val extras: NowPlayingExtras = NowPlayingExtras.inThisProcess,
    private val colourStore: ExtrasColourStore = ExtrasColourStore.inThisProcess(context),
    private val openRequests: OpenRequests = OpenRequests.inThisProcess,
    private val queueReplacements: QueueReplacements = QueueReplacements.inThisProcess,
    private val speedStore: SpeedAndPitchStore = SpeedAndPitchStore.inThisProcess(context),
) : PlayerHostApi, QueueEditHostApi, SleepTimerHostApi {
    private val scope: CoroutineScope = MainScope()
    private val controllerFuture = MediaController.Builder(
        context,
        SessionToken(context, ComponentName(context, PlaybackService::class.java)),
    ).buildAsync()
    private var positionTicks: Job? = null
    private val words = AppLanguage.inThisProcess(context)
    private val openedFiles = OpenedFiles.inThisProcess(context)
    private val openedFileReader = OpenedFileReader(context)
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

    private val sleepTimerChanged = SleepControlsLink.Listener { status ->
        send { sleepTimerEvents.onSleepTimerChanged(toData(status)) }
    }

    private val listener = object : Player.Listener {
        override fun onEvents(player: Player, changes: Player.Events) = pushState(player)

        override fun onIsPlayingChanged(isPlaying: Boolean) {
            if (isPlaying) startPositionTicks() else stopPositionTicks()
        }
    }

    init {
        // Like and Shuffle taps from the notification, the lock screen and the widgets go to Flutter.
        extras.connect(::sendTap)
        openRequests.onChanged = { send { events.onOpenRequested() } }
        queueReplacements.keepIn(context.noBackupFilesDir)
        queueReplacements.onChanged = { change ->
            send {
                events.onQueueReplacedByService(bridged(change))
                // Delivered: a later start must not hand the same change over again.
                queueReplacements.clear(change)
            }
        }
        playInbox.addListener(playRecorded)
        PlaybackFailures.inThisProcess.addListener(songFailed)
        SleepControlsLink.inThisProcess.addListener(sleepTimerChanged)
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
        openedFileId: Long?,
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
        val before = (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId.toLongOrNull() }
        openedFiles.onQueueReplaced(before, items.map { it.songId }, openedFileId, isPlayed = playWhenReady)
        player.setMediaItems(toKnownMediaItems(items), startIndex.toInt(), startPositionMs)
        openedFiles.onQueueSet(items.map { it.songId })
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

    override suspend fun replaceAroundCurrent(
        currentIndex: Long,
        before: List<QueueItem>,
        fromIndex: Long,
        upcoming: List<QueueItem>,
    ) {
        val player = controller()
        SongsAroundCurrent.replace(player, currentIndex, toKnownMediaItems(before), fromIndex, toKnownMediaItems(upcoming))
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
    }

    override suspend fun updateSongFacts(items: List<QueueItem>) =
        QueueFacts.update(controller(), toKnownMediaItems(items))

    override suspend fun setRepeatMode(mode: RepeatMode) {
        controller().repeatMode = QueueItemMapping.toMedia3RepeatMode(mode)
    }

    override suspend fun getState(): PlayerState = QueueItemMapping.toPlayerState(controller())

    override suspend fun restoreSavedQueue(): Boolean {
        // Connected, so the service runs and has linked itself.
        val player = controller()
        if (player.currentMediaItem != null) return false
        return SavedQueueRestoreLink.inThisProcess.restorePaused().await()
    }

    /**
     * ExoPlayer keeps playback parameters across songs, so one call covers the session. Saved
     * too, for a service that starts without Flutter.
     */
    override suspend fun setSpeedAndPitch(speed: Double, pitchSemitones: Double) {
        speedStore.save(speed, pitchSemitones)
        controller().playbackParameters = SpeedAndPitch.toPlaybackParameters(speed, pitchSemitones)
    }

    override suspend fun startSleepTimer(minutes: Long) = sleepTimer().startMinutes(minutes.toInt())

    override suspend fun startSleepTimerAtEndOfSong() = sleepTimer().startEndOfSong()

    override suspend fun turnOffSleepTimer() = sleepTimer().turnOff()

    override suspend fun getSleepTimer(): SleepTimerData = toData(sleepTimer().status)

    /** Connected, so the service runs and has linked its timer. */
    private suspend fun sleepTimer(): SleepControls {
        controller()
        return SleepControlsLink.inThisProcess
    }

    private fun toData(status: SleepTimerStatus) = when (status) {
        SleepTimerStatus.Off -> SleepTimerData(SleepTimerKind.OFF, minutes = 0, remainingMs = 0)
        is SleepTimerStatus.AfterMinutes ->
            SleepTimerData(SleepTimerKind.AFTER_MINUTES, status.minutes.toLong(), status.remainingMs)
        SleepTimerStatus.EndOfSong -> SleepTimerData(SleepTimerKind.END_OF_SONG, minutes = 0, remainingMs = 0)
    }

    override fun setNowPlayingExtras(
        songId: Long?,
        isFavourite: Boolean,
        shuffle: ExtrasShuffle,
        shuffleAfterTap: ExtrasShuffle,
    ) = extras.update(ExtrasFromApp(songId, isFavourite, stateOf(shuffle), stateOf(shuffleAfterTap)))

    private fun stateOf(shuffle: ExtrasShuffle) = when (shuffle) {
        ExtrasShuffle.OFF -> ShuffleState.OFF
        ExtrasShuffle.RANDOM -> ShuffleState.RANDOM
        ExtrasShuffle.SIMILARITY -> ShuffleState.SIMILARITY
    }

    override fun setWidgetColours(
        light: List<Long>,
        dark: List<Long>,
        themeMode: String,
        songId: Long?,
        songStyle: String,
        ownLight: List<Long>,
        ownDark: List<Long>,
    ) {
        val sent = ColoursFromApp(
            light = coloursOf(light),
            dark = coloursOf(dark),
            themeMode = ExtrasThemeMode.entries.firstOrNull { it.name == themeMode }
                ?: throw IllegalArgumentException("Unknown themeMode $themeMode"),
            songId = songId,
            songStyle = SongColourStyle.entries.firstOrNull { it.name == songStyle }
                ?: throw IllegalArgumentException("Unknown songStyle $songStyle"),
            ownLight = coloursOf(ownLight),
            ownDark = coloursOf(ownDark),
        )
        colourStore.save(sent)
        extras.updateColours(sent)
    }

    override fun takeOpenRequest(): String? = openRequests.take()

    override suspend fun readOpenedFile(songId: Long): OpenedFile? {
        val uri = openedFiles.uriOf(songId) ?: return null
        val facts = openedFileReader.read(uri)
        return OpenedFile(
            songId = songId,
            canOpen = facts.canOpen,
            mediaStoreId = facts.mediaStoreId,
            fileName = facts.fileName,
            sizeBytes = facts.sizeBytes,
            title = facts.title,
            artist = facts.artist,
            album = facts.album,
            durationMs = facts.durationMs,
        )
    }

    override suspend fun takeQueueReplacement(): ServiceQueueReplacement? =
        withContext(Dispatchers.IO) { queueReplacements.take() }?.let(::bridged)

    private fun bridged(change: QueueReplacement) = ServiceQueueReplacement(
        songIds = change.songIds,
        source = change.source,
        listKind = change.list?.kind,
        listId = change.list?.id,
        listName = change.list?.name,
    )

    private fun sendTap(tap: ExtrasTap) = send {
        when (tap) {
            is ExtrasTap.Like -> events.onLikeTapped(tap.songId)
            ExtrasTap.Shuffle -> events.onShuffleTapped()
        }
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
        extras.disconnect()
        openRequests.onChanged = null
        playInbox.removeListener(playRecorded)
        PlaybackFailures.inThisProcess.removeListener(songFailed)
        SleepControlsLink.inThisProcess.removeListener(sleepTimerChanged)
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
            if (OpenedFiles.isOpenedFile(item.songId)) {
                requireNotNull(openedFiles.uriOf(item.songId)) { "File ${item.songId} is no longer open" }
            } else {
                KnownSongs.inThisProcess.remember(item.songId, item.mediaStoreId)
            }
            QueueItemMapping.toMediaItem(item, words.text(R.string.unknown_artist))
        }

    private fun requireQueueIndex(player: Player, index: Long) {
        require(index in 0 until player.mediaItemCount) {
            "Index $index is outside the queue of ${player.mediaItemCount} songs"
        }
    }

    companion object {
        private const val TAG = "PlayerBridge"

        /** docs/architecture.md: state is sent every 500 ms while playing. */
        private const val POSITION_TICK_MS = 500L

        /** The 8 widget colours sent by Flutter, as ARGB ints. */
        fun coloursOf(values: List<Long>): ExtrasColours {
            require(values.size == 8) { "Expected 8 colours, got ${values.size}" }
            val v = values.map { it.toInt() }
            return ExtrasColours(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7])
        }
    }
}
