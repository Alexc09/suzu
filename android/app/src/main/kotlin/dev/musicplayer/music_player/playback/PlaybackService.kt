package dev.musicplayer.music_player.playback

import android.app.PendingIntent
import android.content.ComponentName
import android.content.Intent
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.session.CacheBitmapLoader
import androidx.media3.session.MediaLibraryService
import androidx.media3.session.MediaSession
import com.google.common.util.concurrent.ListeningExecutorService
import com.google.common.util.concurrent.MoreExecutors
import androidx.core.content.ContextCompat
import dev.musicplayer.music_player.BuildConfig
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.extras.QueueReplacements
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.openfile.OpenedFiles
import dev.musicplayer.music_player.car.CarApps
import dev.musicplayer.music_player.car.CarArtwork
import dev.musicplayer.music_player.car.CarLibrarySession
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.QueueAddresses
import dev.musicplayer.music_player.car.ResourceCarWords
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.songfile.SafeExtractors
import dev.musicplayer.music_player.sound.PlayingSongLeveller
import dev.musicplayer.music_player.sound.SongLoudnessLookup
import dev.musicplayer.music_player.sound.SongLoudnessStore
import dev.musicplayer.music_player.sound.SongLoudnessTracker
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundAudioProcessor
import dev.musicplayer.music_player.sound.SoundEngine
import dev.musicplayer.music_player.sound.SoundRenderersFactory
import java.io.IOException
import java.util.concurrent.Executors
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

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
    private var carLibrary: CarLibrarySession? = null
    /** The app sent its songs again, or covers changed ([CoverVersions]). */
    private val songsOrCoversChanged: () -> Unit = {
        // From the bridge's thread: tell connected cars on the session's thread.
        ContextCompat.getMainExecutor(this).execute {
            val session = session ?: return@execute
            carLibrary?.reloadChangedLists(session)
            queueAddresses?.refresh()
            nowPlayingSurfaces?.pushToWidgets()
        }
    }
    private var queueAddresses: QueueAddresses? = null
    private var playStats: PlayStatsTracker? = null
    private var soundProcessor: SoundAudioProcessor? = null
    private var songLeveller: PlayingSongLeveller? = null
    private var playbackExtras: PlaybackExtras? = null
    private var fileHold: PlayingFileHold? = null
    private lateinit var failureListener: PlaybackErrors
    private var watchdog: PlaybackWatchdog? = null
    private var freshOutput: FreshAudioOutput? = null
    private var pausedControls: PausedControls? = null
    private var queueKeeper: SavedQueueKeeper? = null
    private var savedQueueStarter: SavedQueueStarter? = null
    private val shutdownListener = ShutdownListener(this) { queueKeeper?.onShutdown() }
    private val foregroundPromise = ForegroundPromise(this)
    @OptIn(UnstableApi::class) // triggerNotificationUpdate
    private val mediaCard = MediaCard(this, { session }, ::triggerNotificationUpdate)

    private var nowPlayingSurfaces: NowPlayingSurfaces? = null
    private val scope = MainScope()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val playStatsListener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) {
            playStats?.onPlayingChanged(isPlaying)
        }

        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
            // The same song goes on, only from its file's new address.
            if (queueAddresses?.takeRenewal(mediaItem, reason) == true) return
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
        val tempoStore = SongTempoStore.of(this)
        val bpmOf = { songId: Long -> KnownSongs.inThisProcess.mediaStoreIdOf(songId)?.let(tempoStore::bpm) }
        val loudnessTracker = SongLoudnessTracker(loudnessLookup::loudnessOf, bpmOf)
        val processor = soundEngine.newProcessor(loudnessTracker)
        soundProcessor = processor
        val playbackChoices = PlaybackChoicesStore.inThisProcess(this)
        val renderers = SoundRenderersFactory(this, processor, loudnessTracker, soundEngine.levelTap) { sink ->
            GaplessChoiceAudioSink(sink) { playbackChoices.choices().isGapless }
        }
        val stamps = SongFileStamps(this)
        val player = ExoPlayer.Builder(this, renderers, DefaultMediaSourceFactory(stamps.dataSources, SafeExtractors()))
            .setAudioAttributes(musicAttributes(), /* handleAudioFocus= */ true)
            .setHandleAudioBecomingNoisy(true)
            .setWakeMode(C.WAKE_MODE_LOCAL)
            .build()
        // Flutter sends it again when it runs; without Flutter (the car, a widget) this keeps
        // the speed and pitch in step with the sound effects, which Kotlin restores itself.
        player.playbackParameters = SpeedAndPitchStore.inThisProcess(this).parameters()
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
        val placeInNewFile = PlaceInNewFile(player)
        failureListener = PlaybackErrors(player, { session }, stamps, placeInNewFile) { watchdog?.logStackNow(it) }
        player.addListener(failureListener)
        player.addListener(placeInNewFile)
        watchdog = PlaybackWatchdog(
            player.playbackLooper,
            describeState = { describePlayback(soundEngine, playbackChoices, processor) },
            unfreeze = processor::requestUnfreeze,
            onThawed = processor::cancelUnfreeze,
        ).also(PlaybackWatchdog::start)
        fileHold = PlayingFileHold(player, KnownSongs.inThisProcess::mediaStoreIdOf, WakeLockKeepAwake(this)).also {
            player.addListener(it)
            PlayingFileHoldLink.inThisProcess.link(it)
        }
        freshOutput = FreshAudioOutput(player, mainHandler, SystemClock::elapsedRealtime) {
            "Output: ${soundEngine.activeOutputId}"
        }.also {
            player.addListener(it)
            player.addAnalyticsListener(it.newOutputs)
        }
        songLeveller = PlayingSongLeveller(player, processor, loudnessLookup, bpmOf).also(player::addListener)
        val addresses = QueueAddresses(player, KnownSongs.inThisProcess::mediaStoreIdOf).also(player::addListener)
        queueAddresses = addresses
        val executor = MoreExecutors.listeningDecorator(Executors.newSingleThreadExecutor())
        artworkExecutor = executor
        val openedFiles = OpenedFiles.inThisProcess(this)
        val savedQueue = SavedQueueStore.inThisProcess(this)
        queueKeeper = SavedQueueKeeper(
            player,
            isPrivate = { OpenedFiles.isOpenedFile(it) || openedFiles.hidesDetailsOf(it) },
            save = savedQueue::save,
            isKeptAfterClose = { playbackChoices.choices().isKeepQueueOn },
        ).also(player::addListener)
        shutdownListener.start()
        val queueStarter = SavedQueueStarter(
            this,
            savedQueue,
            player,
            { session },
            libraryExecutor = { carExecutor },
            addSession = ::addSession,
            redrawWidgets = { nowPlayingSurfaces?.redrawWidgets() },
        )
        savedQueueStarter = queueStarter
        SavedQueueRestoreLink.inThisProcess.run {
            isSwipedAway = false
            link(queueStarter.restoreForApp)
        }
        val callback = PlaybackSessionCallback(
            guard,
            KnownSongs.inThisProcess::mediaStoreIdOf,
            carLibrarySession().also { carLibrary = it },
            openedFileUriOf = openedFiles::uriOf,
            hiddenTitleOf = { songId ->
                if (openedFiles.hidesDetailsOf(songId)) AppLanguage.inThisProcess(this).text(R.string.opened_file_hidden_title) else null
            },
            onCarQueue = { openedFiles.onQueueStarts(emptyList(), openedFileId = null) },
            resumeQueue = queueStarter.resumeQueue,
            onSkipWithoutQueue = { skip -> savedQueueStarter?.goOnWithSavedQueue(skip) },
            isRealCarApp = CarApps(packageManager)::isReal,
            onCarConnected = { packageName -> CarArtwork.grantTo(this, packageName) },
        )
        val cardOfEndedApp = mediaCard.takeOverShownCard()
        setMediaNotificationProvider(mediaCard.bellNotificationProvider())
        session = MediaLibrarySession.Builder(this, startPlaybackExtras(player, playbackChoices, addresses), callback)
            .setSessionActivity(openAppIntent())
            .setBitmapLoader(CacheBitmapLoader(SongArtworkBitmapLoader(ArtworkLoader(this), executor)))
            .build()
        nowPlayingSurfaces = NowPlayingSurfaces(this, { session }, mainHandler).also { it.start(player) }
        cardOfEndedApp?.let(mediaCard::correct)
        val language = AppLanguage.inThisProcess(this)
        val languages = language.changes()
        val queueWords = QueueWords(language)
        scope.launch { languages.collect { onLanguageChanged(queueWords) } }
    }

    /** The app shows another language: the queue's words, the buttons, the notification and the car's lists too. */
    @OptIn(UnstableApi::class) // triggerNotificationUpdate
    private fun onLanguageChanged(queueWords: QueueWords) {
        session?.let { queueWords.refresh(it.player) }
        nowPlayingSurfaces?.refreshButtons()
        triggerNotificationUpdate()
        session?.let { carLibrary?.reloadChangedLists(it) }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        foregroundPromise.onStart()
        if (savedQueueStarter?.startFromWidget(intent) == true) return START_NOT_STICKY
        if (BuildConfig.IS_FREEZE_SWITCH_ON && intent?.action == ACTION_FREEZE_FOR_TEST) {
            Log.w(TAG, "Freeze test switch: the playback thread spins in the sound step now")
            soundProcessor?.freezeForTest()
            return START_NOT_STICKY
        }
        return super.onStartCommand(intent, flags, startId)
    }

    /**
     * Settings › Playback (fades, skip silence, calls, headphones): returns the player the session
     * uses, whose play and pause go through the fade.
     */
    private fun startPlaybackExtras(player: ExoPlayer, choices: PlaybackChoicesStore, addresses: QueueAddresses): Player {
        val dismissed = DismissedNotification(::setShowNotificationForIdlePlayer)
        player.addListener(dismissed)
        val paused = startPausedControls(player)
        val extras = PlaybackExtras(
            player,
            choices,
            getSystemService(AudioManager::class.java),
            onStoppedByController = {
                dismissed.onStoppedByController()
                paused.onStoppedByController()
                queueKeeper?.onStoppedByController()
            },
            replaceSongs = addresses::replaceSongs,
        )
        extras.start()
        playbackExtras = extras
        return extras.sessionPlayer
    }

    /** The controls of paused music stay on the lock screen and in the notifications: [PausedControls]. */
    private fun startPausedControls(player: Player): PausedControls = PausedControls(
        player,
        AndroidShowAgainAlarm(this),
        SelfBoundService(applicationContext, ComponentName(this, PlaybackService::class.java)),
        SystemClock::elapsedRealtime,
        showAgain = mediaCard::showAgain,
    ).also {
        player.addListener(it)
        pausedControls = it
        PausedControlsReceiver.running = it
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        SavedQueueRestoreLink.inThisProcess.isSwipedAway = true
        // Without music Android may end the process at once, before onDestroy.
        if (!isPlaybackOngoing) queueKeeper?.end(isSwipedAway = true)
        pausedControls?.onAppClosed()
        foregroundPromise.keepNow()
        super.onTaskRemoved(rootIntent)
    }

    private fun stopPlaybackExtras() {
        playbackExtras?.release()
        playbackExtras = null
    }

    /** The car's browse tree, read from the app's last snapshot, off the main thread. */
    private fun carLibrarySession(): CarLibrarySession {
        QueueReplacements.inThisProcess.keepIn(noBackupFilesDir)
        val store = CarLibraryStore.inThisProcess(this)
        store.addListener(songsOrCoversChanged)
        CoverVersions.inThisProcess.addListener(songsOrCoversChanged)
        carLibraryStore = store
        val executor = MoreExecutors.listeningDecorator(Executors.newSingleThreadExecutor())
        carExecutor = executor
        // Its songs and cover versions are known before the app sends a new list, so only what changed does.
        executor.execute { store.current() }
        val inbox = PlayHistoryInbox.inThisProcess(this)
        val artworkAuthority = CarArtwork.authority(this)
        return CarLibrarySession(
            store = store,
            words = ResourceCarWords(AppLanguage.inThisProcess(this)),
            waitingPlays = { inbox.waiting(WAITING_PLAYS_FOR_RECENT) },
            artworkUriOf = { mediaStoreId -> CarArtwork.uriOf(artworkAuthority, mediaStoreId) },
            songsOnPhone = { SongsOnPhone.read(contentResolver) },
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
        scope.cancel()
        foregroundPromise.onDestroy()
        watchdog?.stop()
        watchdog = null
        freshOutput?.release()
        freshOutput = null
        PausedControlsReceiver.running = null
        pausedControls?.end()
        pausedControls = null
        shutdownListener.stop()
        queueKeeper?.end(SavedQueueRestoreLink.inThisProcess.isSwipedAway)
        queueKeeper = null
        savedQueueStarter?.let {
            SavedQueueRestoreLink.inThisProcess.unlink(it.restoreForApp)
            it.end()
        }
        savedQueueStarter = null
        session?.player?.let { nowPlayingSurfaces?.stop(it) }
        nowPlayingSurfaces = null
        fileHold?.let(PlayingFileHoldLink.inThisProcess::unlink)
        fileHold = null
        stopPlaybackExtras()
        bluetoothGuard?.stop()
        bluetoothGuard = null
        playStats?.finish()
        playStats = null
        session?.run {
            player.removeListener(playStatsListener)
            player.removeListener(failureListener)
            songLeveller?.let(player::removeListener)
            queueAddresses?.let(player::removeListener)
            player.release()
            release()
        }
        session = null
        songLeveller = null
        queueAddresses = null
        soundProcessor?.let(SoundEngine.inThisProcess(this)::release)
        soundProcessor = null
        artworkExecutor?.shutdownNow()
        artworkExecutor = null
        CoverVersions.inThisProcess.removeListener(songsOrCoversChanged)
        carLibraryStore?.removeListener(songsOrCoversChanged)
        carLibraryStore = null
        carLibrary = null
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
        // The history holds library songs only.
        if (OpenedFiles.isOpenedFile(song.songId)) return
        try {
            inbox.add(song)
        } catch (e: IOException) {
            // A full disk must not stop the music; only this one play is lost.
            Log.e(TAG, "Play of song ${song.songId} not saved", e)
        }
    }

    /** One line for the watchdog's log. Any thread: each part is safe to read from any thread. */
    private fun describePlayback(engine: SoundEngine, choices: PlaybackChoicesStore, processor: SoundAudioProcessor): String {
        val parameters = failureListener.playerParameters
        return "Speed ${parameters.speed} (sound step ${processor.speedInSoundStep}), pitch ${parameters.pitch}, " +
            "skip silence ${choices.choices().isSkipSilenceOn}, effects ${engine.soundEffects()}"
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

        /** Freezes the playback thread on purpose; only in builds made with the freezeSwitch Gradle property. */
        const val ACTION_FREEZE_FOR_TEST = "dev.musicplayer.music_player.FREEZE_FOR_TEST"

        /** Unsaved plays read for the car's Recently played; the app saves them often. */
        const val WAITING_PLAYS_FOR_RECENT = 200
    }
}
