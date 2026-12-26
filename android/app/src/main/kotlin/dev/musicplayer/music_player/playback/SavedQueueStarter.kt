package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.content.ContextCompat
import androidx.media3.common.Player
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSession.MediaItemsWithStartPosition
import com.google.common.util.concurrent.FutureCallback
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.MoreExecutors
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.openfile.OpenedFiles
import dev.musicplayer.music_player.widget.WidgetActionReceiver
import dev.musicplayer.music_player.widget.WidgetShuffleAll
import dev.musicplayer.music_player.widget.WidgetStartToken
import java.util.concurrent.Executor

/**
 * Brings music back when the player has no queue, because Android ended the app since: the saved
 * queue goes on ([QueueResumption]), or the widgets' "Shuffle all" starts. Runs on the main thread.
 */
class SavedQueueStarter(
    private val context: Context,
    savedQueue: SavedQueueStore,
    private val player: Player,
    private val session: () -> MediaLibrarySession?,
    /** Reads the library off the main thread; null once the service has ended. */
    private val libraryExecutor: () -> Executor?,
    /** Makes the service know the session, so that Media3 shows its notification. */
    private val addSession: (MediaSession) -> Unit,
    private val redrawWidgets: () -> Unit,
) {
    /** Every way to bring the queue back goes through [resumeQueue], and so through this. */
    private val savedQueueTry = SavedQueueTry(player, savedQueue).also(player::addListener)

    /** Play found no queue: the saved one goes on. */
    val resumeQueue: () -> ListenableFuture<MediaItemsWithStartPosition> = queueResumption(savedQueue)

    /**
     * The app opened with no queue: the saved queue comes back paused, so the app shows what played
     * last ([SavedQueueRestoreLink], which knows this function by its identity: keep it one value).
     */
    val restoreForApp: () -> ListenableFuture<Boolean> = restore@{
        val sessionPlayer = session()?.player
        if (sessionPlayer == null || sessionPlayer.currentMediaItem != null) {
            return@restore Futures.immediateFuture(false)
        }
        val restored = Futures.transform(resumeQueue(), { found ->
            sessionPlayer.setMediaItems(found.mediaItems, found.startIndex, found.startPositionMs)
            sessionPlayer.playWhenReady = false
            sessionPlayer.prepare()
            true
        }, MoreExecutors.directExecutor())
        // None saved, none of its songs left, or another queue came first.
        Futures.catching(restored, Exception::class.java, { false }, MoreExecutors.directExecutor())
    }

    private fun queueResumption(savedQueue: SavedQueueStore): () -> ListenableFuture<MediaItemsWithStartPosition> {
        val resumption = QueueResumption(
            savedQueue,
            library = CarLibraryStore.inThisProcess(context)::current,
            songsOnPhone = { SongsOnPhone.read(context.contentResolver) },
            itemOf = { LibrarySongItem.of(AppLanguage.inThisProcess(context), it) },
            mainThread = ContextCompat.getMainExecutor(context),
        )
        return {
            resumption.resume { repeatMode ->
                savedQueueTry.begin()
                OpenedFiles.inThisProcess(context).onQueueStarts(emptyList(), openedFileId = null)
                player.repeatMode = repeatMode
                // With a headset key Media3 may not know the session yet (startFromWidget).
                session()?.let(addSession)
            }.also { it.onFailure(redrawWidgets) } // Without the last song.
        }
    }

    /** The service ends in the usual way. */
    fun end() = savedQueueTry.end()

    private fun ListenableFuture<*>.onFailure(then: () -> Unit) = Futures.addCallback(
        this,
        object : FutureCallback<Any?> {
            override fun onSuccess(result: Any?) = Unit
            override fun onFailure(t: Throwable) = then()
        },
        MoreExecutors.directExecutor(),
    )

    /**
     * The widgets' "Shuffle all" (nothing played yet), and their Play, Next and Previous after
     * Android ended the app. False for any other intent.
     */
    fun startFromWidget(intent: Intent?): Boolean {
        val start: () -> Unit = when (intent?.action) {
            WidgetActionReceiver.ACTION_SHUFFLE_ALL -> ::shuffleAllForWidget
            WidgetActionReceiver.ACTION_PLAY -> ({ goOnForWidget() })
            WidgetActionReceiver.ACTION_NEXT -> ({ goOnForWidget(QueueSkip.NEXT) })
            WidgetActionReceiver.ACTION_PREVIOUS -> ({ goOnForWidget(QueueSkip.PREVIOUS) })
            else -> return false
        }
        // The service is exported: only the widget receiver's one-time token counts.
        if (!WidgetStartToken.consume(intent.getStringExtra(WidgetActionReceiver.EXTRA_TOKEN))) return true
        // Media3 shows the notification, and keeps the service in the foreground, only for a session
        // it knows. It learns of one when a controller connects, and here none has to.
        session()?.let(addSession)
        start()
        return true
    }

    /** The saved queue goes on; with none (or none of its songs left), Shuffle all. */
    private fun goOnForWidget(skip: QueueSkip? = null) = goOnWithSavedQueue(skip, orElse = ::shuffleAllForWidget)

    /** Plays the saved queue, after the [skip] if there is one. [orElse]: there is no queue to play. */
    fun goOnWithSavedQueue(skip: QueueSkip?, orElse: () -> Unit = {}) {
        Futures.addCallback(
            resumeQueue(),
            object : FutureCallback<MediaItemsWithStartPosition> {
                override fun onSuccess(result: MediaItemsWithStartPosition) {
                    val player = session()?.player ?: return
                    player.setMediaItems(result.mediaItems, result.startIndex, result.startPositionMs)
                    skip?.on(player)
                    player.prepare()
                    player.play()
                }

                override fun onFailure(t: Throwable) {
                    val player = session()?.player ?: return
                    // A second quick tap finds the queue that the first one started.
                    if (player.currentMediaItem == null) orElse() else skip?.on(player)
                }
            },
            MoreExecutors.directExecutor(),
        )
    }

    /** See [WidgetShuffleAll]. */
    private fun shuffleAllForWidget() {
        val executor = libraryExecutor() ?: return
        val store = CarLibraryStore.inThisProcess(context)
        executor.execute {
            val songs = try {
                store.current().songs.filter(SongsOnPhone.read(context.contentResolver)::has)
            } catch (e: RuntimeException) {
                // The user took the music permission back, or MediaStore is not ready: as without songs.
                Log.w(TAG, "The songs on the phone could not be read", e)
                emptyList()
            }
            ContextCompat.getMainExecutor(context).execute {
                val player = session()?.player ?: return@execute
                WidgetShuffleAll.start(songs, replaceQueue = { shuffled ->
                    OpenedFiles.inThisProcess(context).onQueueStarts(emptyList(), openedFileId = null)
                    player.setMediaItems(shuffled.map { LibrarySongItem.of(AppLanguage.inThisProcess(context), it) }, 0, 0L)
                    player.prepare()
                    player.play()
                })
            }
        }
    }

    private companion object {
        const val TAG = "SavedQueueStarter"
    }
}
