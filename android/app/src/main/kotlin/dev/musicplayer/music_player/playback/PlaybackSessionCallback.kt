package dev.musicplayer.music_player.playback

import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.util.Log
import android.view.KeyEvent
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.LibraryResult
import androidx.media3.session.MediaLibraryService.LibraryParams
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSession.ConnectionResult
import androidx.media3.session.MediaSession.MediaItemsWithStartPosition
import androidx.media3.session.SessionCommand
import androidx.media3.session.SessionCommands
import androidx.media3.session.SessionResult
import com.google.common.collect.ImmutableList
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.MoreExecutors
import dev.musicplayer.music_player.car.CarApps
import dev.musicplayer.music_player.car.CarLibrarySession
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.SessionButtons

/**
 * Session rules: who may control the player, how queue items become playable, and which media
 * keys to drop.
 *
 * The service is exported (Android Auto, the system media controls and other apps find it), so
 * any app can connect. Only trusted controllers may change the queue, and even then the player
 * only plays songs this app queued itself ([mediaStoreIdOf]), from a MediaStore URI built here, and
 * files the user opened with this app from another one ([openedFileUriOf]).
 * A URI sent by a controller is never played, so another app can't use this app to open files,
 * web addresses or other apps' content.
 *
 * Android Auto and Android Automotive browse the library through [carLibrary] (the car's menu,
 * search and voice requests).
 */
class PlaybackSessionCallback(
    private val bluetoothGuard: BluetoothResumeGuard,
    private val mediaStoreIdOf: (songId: Long) -> Long?,
    private val carLibrary: CarLibrarySession,
    /** Like and Shuffle on the notification and lock screen, carried out by the app (extras/). */
    private val extras: NowPlayingExtras = NowPlayingExtras.inThisProcess,
    /** The address of a file opened from another app (openfile/OpenedFiles). */
    private val openedFileUriOf: (songId: Long) -> Uri? = { null },
    /** The title to show instead of a song's details that no other app may read; null for other songs. */
    private val hiddenTitleOf: (songId: Long) -> String? = { null },
    /** The car replaces the queue itself. */
    private val onCarQueue: () -> Unit = {},
    /** The queue from before Android ended the app ([QueueResumption]); fails when there is none. */
    private val resumeQueue: () -> ListenableFuture<MediaItemsWithStartPosition> = {
        Futures.immediateFailedFuture(IllegalStateException("No queue is saved"))
    },
    /** Next or Previous without a queue: the saved queue comes back first. */
    private val onSkipWithoutQueue: (QueueSkip) -> Unit = {},
    /** Whether the app with this name of a car's app really is one ([CarApps]). */
    private val isRealCarApp: (packageName: String) -> Boolean,
    /** Lets a car's own app read the cover URIs of the browse rows. */
    private val onCarConnected: (packageName: String) -> Unit,
) : MediaLibrarySession.Callback {

    /**
     * Trusted controllers (this app, the system UI, apps with media-control permission or an
     * enabled notification listener: see ControllerInfo.isTrusted) and the car's own app get
     * Media3's full defaults; the car gets no shuffle switch, because shuffle in this app
     * reorders the queue itself ("Shuffle all" is in the car's
     * Library tab). Other apps, Bluetooth and headset buttons included, get playback buttons only.
     */
    @OptIn(UnstableApi::class) // ControllerInfo.isTrusted
    override fun onConnectAsync(
        session: MediaSession,
        controller: MediaSession.ControllerInfo,
    ): ListenableFuture<ConnectionResult> {
        val result = ConnectionResult.AcceptedResultBuilder(session, controller)
        when {
            isCar(session, controller) -> {
                onCarConnected(controller.packageName)
                result.setAvailablePlayerCommands(
                    ConnectionResult.DEFAULT_PLAYER_COMMANDS.buildUpon().remove(Player.COMMAND_SET_SHUFFLE_MODE).build(),
                )
                offerExtraButtons(result, isCar = true)
            }
            !controller.isTrusted -> result
                .setAvailableSessionCommands(SessionCommands.EMPTY)
                .setAvailablePlayerCommands(UNTRUSTED_PLAYER_COMMANDS)
                .setMediaButtonPreferences(emptyList())
            else -> offerExtraButtons(result, isCar = false)
        }
        return Futures.immediateFuture(result.build())
    }

    override fun onGetLibraryRoot(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        params: LibraryParams?,
    ): ListenableFuture<LibraryResult<MediaItem>> = carLibrary.onGetLibraryRoot()

    override fun onGetChildren(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        parentId: String,
        page: Int,
        pageSize: Int,
        params: LibraryParams?,
    ): ListenableFuture<LibraryResult<ImmutableList<MediaItem>>> = carLibrary.onGetChildren(parentId, page, pageSize)

    /** Media3 checks that the list is there and keeps the subscription. */
    override fun onSubscribe(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        parentId: String,
        params: LibraryParams?,
    ): ListenableFuture<LibraryResult<Void>> {
        carLibrary.onSubscribe(parentId)
        return super.onSubscribe(session, browser, parentId, params)
    }

    override fun onGetItem(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        mediaId: String,
    ): ListenableFuture<LibraryResult<MediaItem>> = carLibrary.onGetItem(mediaId)

    override fun onSearch(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        query: String,
        params: LibraryParams?,
    ): ListenableFuture<LibraryResult<Void>> = carLibrary.onSearch(session, browser, query, params)

    override fun onGetSearchResult(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        query: String,
        page: Int,
        pageSize: Int,
        params: LibraryParams?,
    ): ListenableFuture<LibraryResult<ImmutableList<MediaItem>>> = carLibrary.onGetSearchResult(query, page, pageSize)

    @OptIn(UnstableApi::class) // ControllerInfo.isTrusted
    override fun onAddMediaItems(
        mediaSession: MediaSession,
        controller: MediaSession.ControllerInfo,
        mediaItems: MutableList<MediaItem>,
    ): ListenableFuture<MutableList<MediaItem>> {
        // onConnectAsync already withholds the queue commands; this guards a later change there.
        if (!mayQueue(mediaSession, controller)) {
            Log.w(TAG, "Dropped ${mediaItems.size} queue items from untrusted ${controller.packageName}")
            return Futures.immediateFuture(mutableListOf())
        }
        val playable = mediaItems.mapNotNull(::toPlayableSong)
        logDropped(mediaItems.size - playable.size, controller)
        return Futures.immediateFuture(playable.toMutableList())
    }

    /**
     * A car row or voice request becomes its whole queue in one change ([CarLibrarySession]).
     * Other items: drops unknown ones like [onAddMediaItems] and keeps the start on the
     * requested song.
     */
    override fun onSetMediaItems(
        mediaSession: MediaSession,
        controller: MediaSession.ControllerInfo,
        mediaItems: MutableList<MediaItem>,
        startIndex: Int,
        startPositionMs: Long,
    ): ListenableFuture<MediaItemsWithStartPosition> {
        val mayQueue = mayQueue(mediaSession, controller)
        val carQueue = if (mayQueue) carLibrary.queueFor(mediaItems) else null
        if (carQueue != null) {
            return Futures.transform(carQueue, { queue ->
                onCarQueue()
                MediaItemsWithStartPosition(queue.mediaItems.map { requireNotNull(toPlayableSong(it)) }, queue.startIndex, queue.startPositionMs)
            }, MoreExecutors.directExecutor())
        }
        val rebuilt = if (mayQueue) mediaItems.map(::toPlayableSong) else emptyList()
        val playable = rebuilt.filterNotNull()
        logDropped(mediaItems.size - playable.size, controller)
        if (playable.isEmpty()) {
            // Failing keeps the current queue, instead of replacing it with nothing.
            return Futures.immediateFailedFuture(
                IllegalArgumentException("None of the ${mediaItems.size} requested queue items is a known song"),
            )
        }
        if (startIndex == C.INDEX_UNSET) {
            return Futures.immediateFuture(MediaItemsWithStartPosition(playable, startIndex, startPositionMs))
        }
        val keptBeforeStart = rebuilt.take(startIndex).count { it != null }
        val isStartKept = rebuilt.getOrNull(startIndex) != null
        // If the requested start song was dropped, start at the next kept one, from its beginning.
        val start = if (isStartKept) {
            MediaItemsWithStartPosition(playable, keptBeforeStart, startPositionMs)
        } else {
            MediaItemsWithStartPosition(playable, keptBeforeStart.coerceAtMost(playable.lastIndex), C.TIME_UNSET)
        }
        return Futures.immediateFuture(start)
    }

    /**
     * Play without a queue, from the media card or a headset: the saved queue goes on. Not in the
     * car: Android Auto can send a play by itself when it connects.
     */
    @OptIn(UnstableApi::class) // onPlaybackResumption
    override fun onPlaybackResumption(
        mediaSession: MediaSession,
        controller: MediaSession.ControllerInfo,
        isForPlayback: Boolean,
    ): ListenableFuture<MediaItemsWithStartPosition> =
        if (!isForPlayback || isCar(mediaSession, controller)) {
            Futures.immediateFailedFuture(
                IllegalStateException("No saved queue for ${controller.packageName}"),
            )
        } else {
            resumeQueue()
        }

    /** Like and Shuffle (place 4 and 5): see [offerExtraButtons]. */
    override fun onCustomCommand(
        session: MediaSession,
        controller: MediaSession.ControllerInfo,
        customCommand: SessionCommand,
        args: Bundle,
    ): ListenableFuture<SessionResult> {
        val songId = session.player.currentMediaItem?.mediaId?.toLongOrNull()
        val result = SessionButtons.onCustomCommand(extras, customCommand, songId)
            ?: SessionResult(SessionResult.RESULT_ERROR_NOT_SUPPORTED)
        return Futures.immediateFuture(result)
    }

    /**
     * Trusted controllers may tap Like and Shuffle; both run the app's own rules (Shuffle is not
     * Media3's shuffle switch, which the car is denied above). The car may carry the commands
     * out but is not shown the buttons: its menu is the car design's.
     */
    private fun offerExtraButtons(result: ConnectionResult.AcceptedResultBuilder, isCar: Boolean) {
        SessionButtons.offerTo(result)
        if (isCar) SessionButtons.hideFrom(result)
    }

    @OptIn(UnstableApi::class) // onMediaButtonEvent
    override fun onMediaButtonEvent(
        session: MediaSession,
        controllerInfo: MediaSession.ControllerInfo,
        intent: Intent,
    ): Boolean {
        val keyEvent = keyEventOf(intent) ?: return false
        // Returning true marks the key as handled, so Media3 does not start playback.
        if (bluetoothGuard.shouldIgnore(keyEvent.keyCode, session.player.isPlaying)) return true
        if (session.player.currentMediaItem != null) return false
        // Media3 brings the queue back for Play only ([onPlaybackResumption]).
        QueueSkip.of(keyEvent)?.let { skip ->
            onSkipWithoutQueue(skip)
            return true
        }
        return !isFromOwnButton(intent) && bluetoothGuard.shouldIgnoreAfterStart(keyEvent.keyCode)
    }

    /**
     * A button of the media card or a widget, not a headset key. Android hands on a key without
     * naming the service, or (up to Android 11, to a service that was not running) with the
     * sender's package; before Android 9 the two look the same.
     */
    private fun isFromOwnButton(intent: Intent): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && intent.component != null &&
            !intent.hasExtra(Intent.EXTRA_PACKAGE_NAME)

    /**
     * The item rebuilt as a song this app queued, with the URI of its MediaStore audio row, or
     * null when its media id is not such a song. Nothing else the controller sent is kept: not
     * its URIs, not its request metadata, not its artwork (the notification would load it).
     * The artwork URI is rebuilt here from the song, for [SongArtworkBitmapLoader].
     */
    private fun toPlayableSong(item: MediaItem): MediaItem? {
        val songId = item.mediaId.toLongOrNull() ?: return null
        val openedFile = openedFileUriOf(songId)
        val artworkId = if (openedFile != null) songId else mediaStoreIdOf(songId) ?: return null
        val hiddenTitle = hiddenTitleOf(songId)
        val metadata = if (hiddenTitle != null) {
            HiddenSongDetails.metadata(hiddenTitle)
        } else {
            item.mediaMetadata.buildUpon().setArtworkUri(SongArtwork.uriOf(artworkId)).setArtworkData(null, null).build()
        }
        val playable = MediaItem.Builder().setMediaId(item.mediaId).setMediaMetadata(metadata)
        if (hiddenTitle != null) {
            // Never sent to a controller.
            playable.setTag(
                OwnSongDetails(item.mediaMetadata.title?.toString().orEmpty(), item.mediaMetadata.artist?.toString().orEmpty()),
            )
        }
        if (openedFile != null) {
            // A stated type keeps Media3 from taking an address that ends in .m3u8 or .mpd for a stream.
            playable.setUri(openedFile).setMimeType(MimeTypes.AUDIO_UNKNOWN)
        } else {
            playable.setUri(ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, artworkId))
        }
        return playable.build()
    }

    @OptIn(UnstableApi::class) // ControllerInfo.isTrusted
    private fun mayQueue(session: MediaSession, controller: MediaSession.ControllerInfo) =
        controller.isTrusted || isCar(session, controller)

    /**
     * Android Auto's phone app, or the media centre of a car running Android Automotive. Media3 checks that the name
     * is the caller's own, but not whose app it is.
     */
    @OptIn(UnstableApi::class) // isAutoCompanionController, isAutomotiveController
    private fun isCar(session: MediaSession, controller: MediaSession.ControllerInfo) =
        (session.isAutoCompanionController(controller) || session.isAutomotiveController(controller)) &&
            isRealCarApp(controller.packageName)

    private fun logDropped(droppedCount: Int, controller: MediaSession.ControllerInfo) {
        if (droppedCount > 0) {
            Log.w(TAG, "Dropped $droppedCount queue items that are not known songs, from ${controller.packageName}")
        }
    }

    private fun keyEventOf(intent: Intent): KeyEvent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_KEY_EVENT, KeyEvent::class.java)
        } else {
            @Suppress("DEPRECATION") // The typed overload exists only from Android 13.
            intent.getParcelableExtra(Intent.EXTRA_KEY_EVENT)
        }

    private companion object {
        const val TAG = "PlaybackSession"

        /**
         * Play, pause, seek, next, previous, stop and the current song's details: enough for
         * a watch, a car kit or headset buttons. Nothing that sets or adds queue items. The queue is
         * not offered here either, but its titles are no secret: Android's own media session holds them
         * for Android Auto's queue list, and an app that connects can read them there.
         */
        val UNTRUSTED_PLAYER_COMMANDS: Player.Commands = Player.Commands.Builder()
            .addAll(
                Player.COMMAND_PLAY_PAUSE,
                Player.COMMAND_PREPARE,
                Player.COMMAND_STOP,
                Player.COMMAND_SEEK_TO_DEFAULT_POSITION,
                Player.COMMAND_SEEK_IN_CURRENT_MEDIA_ITEM,
                Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM,
                Player.COMMAND_SEEK_TO_PREVIOUS,
                Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM,
                Player.COMMAND_SEEK_TO_NEXT,
                Player.COMMAND_SEEK_BACK,
                Player.COMMAND_SEEK_FORWARD,
                Player.COMMAND_GET_CURRENT_MEDIA_ITEM,
                Player.COMMAND_GET_METADATA,
            )
            .build()
    }
}
