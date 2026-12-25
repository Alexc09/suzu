package dev.musicplayer.music_player.playback

import android.content.Context
import android.os.Handler
import androidx.core.content.ContextCompat
import androidx.media3.common.C
import androidx.media3.common.Player
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.ResourceSessionButtonWords
import dev.musicplayer.music_player.extras.SessionButtons
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.openfile.OpenedFiles
import dev.musicplayer.music_player.widget.PlayerSnapshot
import dev.musicplayer.music_player.widget.PlayerWidgetUpdater

/**
 * Like and Shuffle on the notification and lock screen ([SessionButtons]) and the home-screen
 * widgets ([PlayerWidgetUpdater]): both follow the player and what Flutter says about the song.
 * Runs on the main thread.
 */
class NowPlayingSurfaces(
    private val context: Context,
    private val session: () -> MediaLibrarySession?,
    private val mainHandler: Handler,
) {
    private val widgets = PlayerWidgetUpdater.inThisProcess(context)
    private val buttonWords = ResourceSessionButtonWords(AppLanguage.inThisProcess(context))
    private val widgetProgressTick = Runnable { pushToWidgets() }
    private val playerListener = object : Player.Listener {
        override fun onEvents(player: Player, events: Player.Events) {
            if (events.contains(Player.EVENT_MEDIA_ITEM_TRANSITION)) refreshButtons()
            pushToWidgets()
        }
    }

    /** Flutter sent a new heart, shuffle state or colours (from any thread). */
    private val extrasChanged: () -> Unit = {
        ContextCompat.getMainExecutor(context).execute {
            refreshButtons()
            pushToWidgets()
        }
    }

    fun start(player: Player) {
        player.addListener(playerListener)
        NowPlayingExtras.inThisProcess.addListener(extrasChanged)
        refreshButtons()
        widgets.push(snapshotOf(player))
    }

    fun stop(player: Player) {
        player.removeListener(playerListener)
        NowPlayingExtras.inThisProcess.removeListener(extrasChanged)
        mainHandler.removeCallbacks(widgetProgressTick)
        // No service, no song: the widgets offer Shuffle all (their buttons could not reach a player).
        widgets.push(null)
    }

    fun refreshButtons() {
        val session = session() ?: return
        val songId = session.player.currentMediaItem?.mediaId?.toLongOrNull()
        session.setMediaButtonPreferences(SessionButtons.preferences(NowPlayingExtras.inThisProcess, songId, buttonWords))
        // The line above sends the buttons to every controller; the car and untrusted ones get none.
        session.connectedControllers
            .filter { SessionButtons.isHiddenFrom(session, it) }
            .forEach { session.setMediaButtonPreferences(it, emptyList()) }
    }

    fun pushToWidgets() {
        val player = session()?.player ?: return
        widgets.push(snapshotOf(player))
        mainHandler.removeCallbacks(widgetProgressTick)
        if (player.isPlaying) mainHandler.postDelayed(widgetProgressTick, WIDGET_PROGRESS_TICK_MS)
    }

    /** Draws the widgets again although the song is the same. */
    fun redrawWidgets() = widgets.redraw()

    private fun snapshotOf(player: Player): PlayerSnapshot? {
        val item = player.currentMediaItem ?: return null
        val songId = item.mediaId.toLongOrNull() ?: return null
        // The widgets are the app's own: they name the song also when the session does not.
        val ownDetails = item.localConfiguration?.tag as? OwnSongDetails
        return PlayerSnapshot(
            songId = songId,
            mediaStoreId = songId.takeIf(OpenedFiles::isOpenedFile) ?: KnownSongs.inThisProcess.mediaStoreIdOf(songId),
            title = ownDetails?.title ?: item.mediaMetadata.title?.toString().orEmpty(),
            artist = ownDetails?.artist ?: item.mediaMetadata.artist?.toString().orEmpty(),
            isPlaying = player.showsPause,
            positionMs = player.currentPosition,
            durationMs = player.duration.takeIf { it != C.TIME_UNSET } ?: 0L,
        )
    }

    private companion object {
        /** How often the 4×2 widget's progress bar moves while playing (each move redraws it). */
        const val WIDGET_PROGRESS_TICK_MS = 10_000L
    }
}
