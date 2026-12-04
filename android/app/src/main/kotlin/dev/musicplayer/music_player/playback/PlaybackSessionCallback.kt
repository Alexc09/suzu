package dev.musicplayer.music_player.playback

import android.content.Intent
import android.os.Build
import android.view.KeyEvent
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaSession
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture

/** Session rules: how queue items become playable, and which media keys to drop. */
class PlaybackSessionCallback(
    private val bluetoothGuard: BluetoothResumeGuard,
) : MediaLibrarySession.Callback {

    /**
     * Media3 strips the playable URI from items a controller sends, so the bridge puts it in
     * requestMetadata.mediaUri and it is restored here.
     */
    override fun onAddMediaItems(
        mediaSession: MediaSession,
        controller: MediaSession.ControllerInfo,
        mediaItems: MutableList<MediaItem>,
    ): ListenableFuture<MutableList<MediaItem>> {
        val playable = mutableListOf<MediaItem>()
        for (item in mediaItems) {
            val uri = item.requestMetadata.mediaUri ?: item.localConfiguration?.uri
                ?: return Futures.immediateFailedFuture(
                    IllegalArgumentException("Queue item ${item.mediaId} has no URI"),
                )
            playable += item.buildUpon().setUri(uri).build()
        }
        return Futures.immediateFuture(playable)
    }

    @OptIn(UnstableApi::class) // onMediaButtonEvent
    override fun onMediaButtonEvent(
        session: MediaSession,
        controllerInfo: MediaSession.ControllerInfo,
        intent: Intent,
    ): Boolean {
        val keyEvent = keyEventOf(intent) ?: return false
        // Returning true marks the key as handled, so Media3 does not start playback.
        return bluetoothGuard.shouldIgnore(keyEvent.keyCode, session.player.isPlaying)
    }

    private fun keyEventOf(intent: Intent): KeyEvent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_KEY_EVENT, KeyEvent::class.java)
        } else {
            @Suppress("DEPRECATION") // The typed overload exists only from Android 13.
            intent.getParcelableExtra(Intent.EXTRA_KEY_EVENT)
        }
}
