package dev.musicplayer.music_player.playback

import android.app.PendingIntent
import android.content.Intent
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.CacheBitmapLoader
import androidx.media3.session.MediaLibraryService
import androidx.media3.session.MediaSession
import com.google.common.util.concurrent.ListeningExecutorService
import com.google.common.util.concurrent.MoreExecutors
import androidx.core.content.ContextCompat
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.car.CarArtwork
import dev.musicplayer.music_player.car.CarLibrarySession
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarMediaId
import dev.musicplayer.music_player.car.ResourceCarWords
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.sound.PlayingSongLeveller
import dev.musicplayer.music_player.sound.SongLoudnessLookup
import dev.musicplayer.music_player.sound.SongLoudnessStore
import dev.musicplayer.music_player.sound.SongLoudnessTracker
import dev.musicplayer.music_player.sound.SoundAudioProcessor
import dev.musicplayer.music_player.sound.SoundEngine
import dev.musicplayer.music_player.sound.SoundRenderersFactory
import java.io.IOException
import java.util.concurrent.Executors

/**
 * Owns the queue and the player. Media3 runs it as a foreground service of type mediaPlayback
 * while playing, and shows the media notification, lock-screen and headset controls.
 * Playback keeps going when the Flutter screen is closed.
 */
class PlaybackService : MediaLibraryService() {
    private var session: MediaLibrarySession? = null
    private var bluetoothGuard: BluetoothResumeGuard? = null
    private var artworkExecutor: ListeningExecutorService? = null
    private var carExecutor: ListeningExecutorService? = null
    private var carLibraryStore: CarLibraryStore? = null
    private val carLibraryChanged: () -> Unit = {
        // From the bridge's thread: tell connected cars on the session's thread.
        ContextCompat.getMainExecutor(this).execute {
            val session = session ?: return@execute
            // The new count is not worked out here; the car asks for the rows again anyway.
            REFRESHED_LISTS.forEach { session.notifyChildrenChanged(it.text, Int.MAX_VALUE, null) }
        }
    }
    private var playStats: PlayStatsTracker? = null
    private var soundProcessor: SoundAudioProcessor? = null
    private var songLeveller: PlayingSongLeveller? = null
    private var playbackExtras: PlaybackExtras? = null
    private var failuresInARow = 0
    private val failureListener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) {
            if (isPlaying) failuresInARow = 0
        }

        override fun onPlayerError(error: PlaybackException) {
            val player = session?.player ?: return
            onSongFailed(player, error)
        }
    }
    private val playStatsListener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) {
            playStats?.onPlayingChanged(isPlaying)
        }

        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
            playStats?.onSongChanged(mediaItem?.let(::songIdOf), songChangeReason(reason))
        }

        override fun onPlaybackStateChanged(playbackState: Int) {
            if (playbackState == Player.STATE_ENDED) playStats?.onQueueEnded()
        }
    }

    override fun onCreate() {
        super.onCreate()
        val soundEngine = SoundEngine.inThisProcess(this)
        val loudnessLookup = SongLoudnessLookup(
            KnownSongs.inThisProcess::mediaStoreIdOf,
            SongLoudnessStore.inThisProcess(this),
        )
        val loudnessTracker = SongLoudnessTracker(loudnessLookup::loudnessOf)
        val processor = soundEngine.newProcessor(loudnessTracker)
        soundProcessor = processor
        val playbackChoices = PlaybackChoicesStore.inThisProcess(this)
        val renderers = SoundRenderersFactory(this, processor, loudnessTracker) { sink ->
            GaplessChoiceAudioSink(sink) { playbackChoices.choices().isGapless }
        }
        val player = ExoPlayer.Builder(this, renderers)
            .setAudioAttributes(musicAttributes(), /* handleAudioFocus= */ true)
            .setHandleAudioBecomingNoisy(true)
            .setWakeMode(C.WAKE_MODE_LOCAL)
            .build()
        val autoPlaySetting = BluetoothAutoPlaySetting(this)
        val guard = BluetoothResumeGuard(
            getSystemService(AudioManager::class.java),
            SystemClock::elapsedRealtime,
            Handler(Looper.getMainLooper()),
            isAutoPlayOn = autoPlaySetting::isOn,
            onAutoPlay = { resumeForBluetooth(player, autoPlaySetting) },
        )
        guard.start()
        bluetoothGuard = guard
        startPlayStats(player)
        player.addListener(failureListener)
        songLeveller = PlayingSongLeveller(player, processor, loudnessLookup).also(player::addListener)
        val executor = MoreExecutors.listeningDecorator(Executors.newSingleThreadExecutor())
        artworkExecutor = executor
        val callback = PlaybackSessionCallback(
            guard,
            KnownSongs.inThisProcess::mediaStoreIdOf,
            carLibrarySession(),
            onCarConnected = { packageName -> CarArtwork.grantTo(this, packageName) },
        )
        session = MediaLibrarySession.Builder(this, startPlaybackExtras(player, playbackChoices), callback)
            .setSessionActivity(openAppIntent())
            .setBitmapLoader(CacheBitmapLoader(SongArtworkBitmapLoader(ArtworkLoader(this), executor)))
            .build()
    }

    /**
     * Settings › Playback (fades, skip silence, calls, headphones): returns the player the session
     * uses, whose play and pause go through the fade.
     */
    private fun startPlaybackExtras(player: ExoPlayer, choices: PlaybackChoicesStore): Player {
        val extras = PlaybackExtras(player, choices, getSystemService(AudioManager::class.java))
        extras.start()
        playbackExtras = extras
        return extras.sessionPlayer
    }

    private fun stopPlaybackExtras() {
        playbackExtras?.release()
        playbackExtras = null
    }

    /** The car's browse tree, read from the app's last snapshot, off the main thread. */
    private fun carLibrarySession(): CarLibrarySession {
        val store = CarLibraryStore.inThisProcess(this)
        store.addListener(carLibraryChanged)
        carLibraryStore = store
        val executor = MoreExecutors.listeningDecorator(Executors.newSingleThreadExecutor())
        carExecutor = executor
        val inbox = PlayHistoryInbox.inThisProcess(this)
        val artworkAuthority = CarArtwork.authority(this)
        return CarLibrarySession(
            store = store,
            words = ResourceCarWords(this),
            waitingPlays = { inbox.waiting(WAITING_PLAYS_FOR_RECENT) },
            artworkUriOf = { mediaStoreId -> CarArtwork.uriOf(artworkAuthority, mediaStoreId) },
            background = executor,
            mainThread = ContextCompat.getMainExecutor(this),
        )
    }

    private fun resumeForBluetooth(player: Player, setting: BluetoothAutoPlaySetting) {
        val shouldResume = BluetoothResumeRule.shouldResume(
            isAutoPlayOn = setting.isOn(),
            isPlaying = player.isPlaying,
            hasSong = player.currentMediaItem != null,
            hasQueueEnded = player.playbackState == Player.STATE_ENDED,
        )
        if (!shouldResume) return
        Log.i(TAG, "Bluetooth output connected: resuming (Start playing when Bluetooth connects is on)")
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
        player.play()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaLibrarySession? =
        session

    override fun onDestroy() {
        stopPlaybackExtras()
        bluetoothGuard?.stop()
        bluetoothGuard = null
        playStats?.finish()
        playStats = null
        session?.run {
            player.removeListener(playStatsListener)
            player.removeListener(failureListener)
            songLeveller?.let(player::removeListener)
            player.release()
            release()
        }
        session = null
        songLeveller = null
        soundProcessor?.let(SoundEngine.inThisProcess(this)::release)
        soundProcessor = null
        artworkExecutor?.shutdownNow()
        artworkExecutor = null
        carLibraryStore?.removeListener(carLibraryChanged)
        carLibraryStore = null
        carExecutor?.shutdownNow()
        carExecutor = null
        super.onDestroy()
    }

    /**
     * Play stats are tracked here, not in the Flutter bridge, because this service runs as long
     * as music plays, also when the app's screen is closed. Each finished song goes to the
     * [PlayHistoryInbox] at once; Flutter saves it when it runs.
     */
    private fun startPlayStats(player: Player) {
        val inbox = PlayHistoryInbox.inThisProcess(this)
        val tracker = PlayStatsTracker(
            nowMs = SystemClock::elapsedRealtime,
            wallClockMs = System::currentTimeMillis,
            onFinished = { song -> recordPlay(inbox, song) },
        )
        tracker.start(player.currentMediaItem?.let(::songIdOf), player.isPlaying)
        player.addListener(playStatsListener)
        playStats = tracker
    }

    private fun recordPlay(inbox: PlayHistoryInbox, song: FinishedSong) {
        try {
            inbox.add(song)
        } catch (e: IOException) {
            // A full disk must not stop the music; only this one play is lost.
            Log.e(TAG, "Play of song ${song.songId} not saved", e)
        }
    }

    /**
     * A song could not be played: log what is needed to find out why, move on to the next song
     * (the player stops in its error state otherwise, with nothing said), and tell Flutter, which
     * says so in plain words.
     */
    private fun onSongFailed(player: Player, error: PlaybackException) {
        failuresInARow++
        val failedIndex = player.currentMediaItemIndex
        val songId = player.currentMediaItem?.let(::songIdOf)
        val format = (player as? ExoPlayer)?.audioFormat
        Log.e(
            TAG,
            "Song $songId could not be played (${error.errorCodeName}) at ${player.currentPosition} of " +
                "${player.duration} ms, item ${failedIndex + 1} of ${player.mediaItemCount}, " +
                "${format?.sampleMimeType} ${format?.sampleRate} Hz ${format?.channelCount} ch, " +
                "speed ${player.playbackParameters.speed}, pitch ${player.playbackParameters.pitch}",
            error,
        )
        val next = SkipAfterFailure.nextIndex(
            failedIndex,
            player.mediaItemCount,
            isRepeatAll = player.repeatMode == Player.REPEAT_MODE_ALL,
            failuresInARow = failuresInARow,
        )
        if (next != null) {
            player.seekTo(next, 0)
            player.prepare()
            player.play()
        }
        if (songId != null) PlaybackFailures.inThisProcess.report(SongFailure(songId, isSkipped = next != null))
    }

    /** The song id in the item's media id (the rule of the bridge's QueueItemMapping.songIdOf). */
    private fun songIdOf(item: MediaItem): Long? = item.mediaId.toLongOrNull()

    private fun songChangeReason(media3Reason: Int): SongChangeReason = when (media3Reason) {
        Player.MEDIA_ITEM_TRANSITION_REASON_AUTO -> SongChangeReason.AUTO_ADVANCE
        Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT -> SongChangeReason.REPEAT
        Player.MEDIA_ITEM_TRANSITION_REASON_SEEK -> SongChangeReason.USER_SKIP
        Player.MEDIA_ITEM_TRANSITION_REASON_PLAYLIST_CHANGED -> SongChangeReason.QUEUE_CHANGED
        else -> error("Unknown Media3 transition reason $media3Reason")
    }

    private fun musicAttributes(): AudioAttributes =
        AudioAttributes.Builder()
            .setUsage(C.USAGE_MEDIA)
            .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
            .build()

    private fun openAppIntent(): PendingIntent =
        PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    private companion object {
        const val TAG = "PlaybackService"

        /**
         * The lists the car reloads when the app sends a new snapshot. A folder or artist page
         * that is open shows the new songs when it is opened again.
         */
        val REFRESHED_LISTS = listOf(
            CarMediaId.Root, CarMediaId.RecentTab, CarMediaId.PlaylistsTab, CarMediaId.MixesTab,
            CarMediaId.LibraryTab, CarMediaId.Favourites, CarMediaId.Folders, CarMediaId.Artists,
        )

        /** Unsaved plays read for the car's Recently played; the app saves them often. */
        const val WAITING_PLAYS_FOR_RECENT = 200
    }
}
