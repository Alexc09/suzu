package dev.musicplayer.music_player

import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.backup.AutomaticBackupScheduler
import dev.musicplayer.music_player.backup.BackgroundBackupGate
import dev.musicplayer.music_player.bridge.AnalysisBridge
import dev.musicplayer.music_player.bridge.AppLanguageBridge
import dev.musicplayer.music_player.bridge.AppLanguageHostApi
import dev.musicplayer.music_player.bridge.AutomaticBackupBridge
import dev.musicplayer.music_player.bridge.AutomaticBackupHostApi
import dev.musicplayer.music_player.bridge.AnalysisEvents
import dev.musicplayer.music_player.bridge.AnalysisHostApi
import dev.musicplayer.music_player.bridge.BatteryBridge
import dev.musicplayer.music_player.bridge.BatteryHostApi
import dev.musicplayer.music_player.bridge.CarBridge
import dev.musicplayer.music_player.bridge.CarHostApi
import dev.musicplayer.music_player.bridge.ChordBridge
import dev.musicplayer.music_player.bridge.ChordEvents
import dev.musicplayer.music_player.bridge.ChordHostApi
import dev.musicplayer.music_player.bridge.LibraryChordsBridge
import dev.musicplayer.music_player.bridge.LibraryChordsEvents
import dev.musicplayer.music_player.bridge.LibraryChordsHostApi
import dev.musicplayer.music_player.bridge.ContrastBridge
import dev.musicplayer.music_player.bridge.ContrastEvents
import dev.musicplayer.music_player.bridge.ContrastHostApi
import dev.musicplayer.music_player.bridge.FrameRateBridge
import dev.musicplayer.music_player.bridge.FrameRateHostApi
import dev.musicplayer.music_player.bridge.LibraryBridge
import dev.musicplayer.music_player.bridge.LibraryHostApi
import dev.musicplayer.music_player.bridge.LyricsBridge
import dev.musicplayer.music_player.bridge.LyricsHostApi
import dev.musicplayer.music_player.bridge.PickedFileBridge
import dev.musicplayer.music_player.bridge.PickedFileHostApi
import dev.musicplayer.music_player.bridge.PlayerBridge
import dev.musicplayer.music_player.bridge.PlayerEvents
import dev.musicplayer.music_player.bridge.PlayerHostApi
import dev.musicplayer.music_player.bridge.SleepTimerEvents
import dev.musicplayer.music_player.bridge.SleepTimerHostApi
import dev.musicplayer.music_player.bridge.SongZipBridge
import dev.musicplayer.music_player.bridge.SongZipEvents
import dev.musicplayer.music_player.bridge.SongZipHostApi
import dev.musicplayer.music_player.bridge.EffectsBridge
import dev.musicplayer.music_player.bridge.EffectsEvents
import dev.musicplayer.music_player.bridge.EffectsHostApi
import dev.musicplayer.music_player.bridge.SoundBridge
import dev.musicplayer.music_player.bridge.SoundEvents
import dev.musicplayer.music_player.bridge.SoundHostApi
import dev.musicplayer.music_player.bridge.BackupFolderBridge
import dev.musicplayer.music_player.bridge.BackupFolderHostApi
import dev.musicplayer.music_player.bridge.SystemBridge
import dev.musicplayer.music_player.bridge.SystemHostApi
import dev.musicplayer.music_player.bridge.TagEditorBridge
import dev.musicplayer.music_player.bridge.TagEditorHostApi
import dev.musicplayer.music_player.bridge.TrimBridge
import dev.musicplayer.music_player.bridge.TrimEvents
import dev.musicplayer.music_player.bridge.TrimHostApi
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.job.AppOnScreen
import dev.musicplayer.music_player.trim.DecoderTrimAudio
import dev.musicplayer.music_player.trim.PartDecoder
import dev.musicplayer.music_player.trim.Mp4AudioCutter
import dev.musicplayer.music_player.trim.SafeTrim
import dev.musicplayer.music_player.trim.TrimFileTypes
import dev.musicplayer.music_player.trim.TrimPreview
import dev.musicplayer.music_player.bridge.QueueEditHostApi
import dev.musicplayer.music_player.bridge.SongFileBridge
import dev.musicplayer.music_player.bridge.SongFileEvents
import dev.musicplayer.music_player.bridge.SongFileHostApi
import dev.musicplayer.music_player.bridge.SongRescueBridge
import dev.musicplayer.music_player.bridge.SongRescueEvents
import dev.musicplayer.music_player.bridge.SongRescueHostApi
import dev.musicplayer.music_player.bridge.SongTrashBridge
import dev.musicplayer.music_player.bridge.SongTrashHostApi
import dev.musicplayer.music_player.trash.MediaManagement
import dev.musicplayer.music_player.trash.MediaStoreTrashStore
import dev.musicplayer.music_player.trash.SongTrash
import android.graphics.Rect
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import dev.musicplayer.music_player.battery.BatterySettingsOpener
import dev.musicplayer.music_player.battery.BatteryUseReader
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.library.MediaStoreScanner
import dev.musicplayer.music_player.lyrics.DirectLrcFileSource
import dev.musicplayer.music_player.lyrics.LyricsFolderGrants
import dev.musicplayer.music_player.lyrics.LyricsFolderPicker
import dev.musicplayer.music_player.lyrics.Media3EmbeddedLyricsReader
import dev.musicplayer.music_player.lyrics.PickedFolderLrcFileSource
import dev.musicplayer.music_player.lyrics.SongLyricsReader
import dev.musicplayer.music_player.playback.BluetoothAutoPlaySetting
import dev.musicplayer.music_player.bridge.PlaybackSettingsHostApi
import dev.musicplayer.music_player.bridge.TimeToActBridge
import dev.musicplayer.music_player.bridge.TimeToActHostApi
import dev.musicplayer.music_player.playback.PlaybackChoicesStore
import dev.musicplayer.music_player.playback.PlaybackSettingsBridge
import dev.musicplayer.music_player.playback.PlayingFileHoldLink
import dev.musicplayer.music_player.playback.SavedQueueRestoreLink
import dev.musicplayer.music_player.sound.Media3ReplayGainReader
import dev.musicplayer.music_player.sound.SongLoudnessStore
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundEngine
import dev.musicplayer.music_player.songwrite.MediaStoreRescuedSongs
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.songwrite.TellAppFirst
import dev.musicplayer.music_player.system.BackupFolderFiles
import dev.musicplayer.music_player.system.ExportFolderPicker
import dev.musicplayer.music_player.system.ExportFolderWriter
import dev.musicplayer.music_player.system.HighContrastText
import dev.musicplayer.music_player.system.HighFrameRateWish
import dev.musicplayer.music_player.system.MediaKeys
import dev.musicplayer.music_player.system.PickedFileCopies
import dev.musicplayer.music_player.system.TextFileSharer
import dev.musicplayer.music_player.tageditor.CoverPicker
import dev.musicplayer.music_player.tageditor.MediaExtractorAudioReader
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.tageditor.PictureFiles
import dev.musicplayer.music_player.tageditor.SafeTagWrite
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import dev.musicplayer.music_player.zip.SongZipExport
import dev.musicplayer.music_player.zip.UnfinishedZip
import dev.musicplayer.music_player.zip.ZipFiles
import android.content.Intent
import android.os.storage.StorageManager
import androidx.work.WorkManager
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterSurfaceView
import io.flutter.embedding.engine.FlutterEngine
import kotlin.concurrent.thread
import kotlinx.coroutines.Dispatchers

/** Wires the Pigeon bridge to the Kotlin library and playback code. */
class MainActivity : FlutterActivity() {
    private val audioPermission by lazy { AudioPermission(this) }
    private val exportFolderPicker by lazy { ExportFolderPicker(this) }
    private val lyricsFolderGrants by lazy { LyricsFolderGrants(applicationContext) }
    private val lyricsFolderPicker by lazy { LyricsFolderPicker(this, lyricsFolderGrants) }
    private val tagWriteAccess by lazy { TagWriteAccess(this) }
    private val coverPicker by lazy { CoverPicker(this) }
    private val mediaKeys by lazy { MediaKeys(getSystemService(AudioManager::class.java)) }
    private val trashStore by lazy { MediaStoreTrashStore(this) }
    private val songFiles by lazy {
        MediaStoreSongFileStore(applicationContext.contentResolver, getSystemService(StorageManager::class.java))
    }
    private val songWrite by lazy {
        SafeSongWrite(
            songFiles,
            SongWriteNotes(File(noBackupFilesDir, "song-writes")),
            MediaStoreRescuedSongs(applicationContext.contentResolver),
        )
    }
    private var playerBridge: PlayerBridge? = null
    private var analysisBridge: AnalysisBridge? = null
    private var soundBridge: SoundBridge? = null
    private var effectsBridge: EffectsBridge? = null
    private var trimBridge: TrimBridge? = null
    private var chordBridge: ChordBridge? = null
    private var libraryChordsBridge: LibraryChordsBridge? = null
    private var songZipBridge: SongZipBridge? = null
    private var songFileBridge: SongFileBridge? = null
    private var contrastBridge: ContrastBridge? = null
    private var flutterSurface: FlutterSurfaceView? = null
    private var isClosedByApp = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A widget's cover or title tap starts the app with "open Now playing". Not again when the
        // screen is rebuilt (turned) or the system brings the app back.
        if (savedInstanceState == null) OpenRequests.inThisProcess.onIntent(intent)
    }

    override fun onStart() {
        super.onStart()
        SavedQueueRestoreLink.inThisProcess.isSwipedAway = false
        AppOnScreen.inThisProcess.onActivityStarted()
    }

    override fun onStop() {
        AppOnScreen.inThisProcess.onActivityStopped()
        super.onStop()
    }

    /** Back on a main page. A swipe in the list of recent apps does not come here. */
    override fun finish() {
        isClosedByApp = true
        super.finish()
    }

    override fun onDestroy() {
        // A service that only runs for this screen hears nothing of a swipe (`onTaskRemoved`), and ends with it.
        if (isFinishing && !isClosedByApp) SavedQueueRestoreLink.inThisProcess.isSwipedAway = true
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        OpenRequests.inThisProcess.onIntent(intent)
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean = mediaKeys.handOn(event) || super.dispatchKeyEvent(event)

    override fun onFlutterSurfaceViewCreated(flutterSurfaceView: FlutterSurfaceView) {
        flutterSurface = flutterSurfaceView
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        LibraryHostApi.setUp(
            messenger,
            LibraryBridge(
                audioPermission,
                MediaStoreScanner(applicationContext.contentResolver),
                ArtworkLoader(applicationContext),
                exportFolderPicker,
            ),
        )
        val bridge = PlayerBridge(applicationContext, PlayerEvents(messenger), SleepTimerEvents(messenger))
        PlayerHostApi.setUp(messenger, bridge)
        QueueEditHostApi.setUp(messenger, bridge)
        SleepTimerHostApi.setUp(messenger, bridge)
        playerBridge = bridge
        SystemHostApi.setUp(
            messenger,
            SystemBridge(
                this,
                exportFolderPicker,
                ExportFolderWriter(applicationContext.contentResolver),
                TextFileSharer(this),
            ),
        )
        val pickedFiles = PickedFileCopies(applicationContext.contentResolver, cacheDir)
        // Backup folder (milestone 4): backups and other files in the folder picked above.
        BackupFolderHostApi.setUp(
            messenger,
            BackupFolderBridge(BackupFolderFiles(applicationContext.contentResolver, pickedFiles)),
        )
        thread(name = "picked-file-leftovers") { pickedFiles.deleteLeftovers() }
        PickedFileHostApi.setUp(messenger, PickedFileBridge(pickedFiles))
        // The background backup job skips its runs while this engine lives (BackgroundBackupGate).
        BackgroundBackupGate.inThisProcess.onScreenEngineStarted()
        AutomaticBackupHostApi.setUp(
            messenger,
            AutomaticBackupBridge(
                AutomaticBackupScheduler(WorkManager.getInstance(applicationContext)),
                BackgroundBackupGate.inThisProcess,
            ),
        )
        val analysis = AnalysisBridge(applicationContext, audioPermission, AnalysisEvents(messenger))
        AnalysisHostApi.setUp(messenger, analysis)
        analysisBridge = analysis
        // Battery helper (milestone 2).
        BatteryHostApi.setUp(
            messenger,
            BatteryBridge(BatteryUseReader(applicationContext), BatterySettingsOpener(this)),
        )
        // Lyrics on the phone (milestone 5). The path is tried first; a folder the user picked
        // covers phones where the music permission cannot see `.lrc` files (Android 10).
        val lyricsReader = SongLyricsReader(
            Media3EmbeddedLyricsReader(applicationContext),
            listOf(
                DirectLrcFileSource(),
                PickedFolderLrcFileSource(applicationContext.contentResolver, lyricsFolderGrants),
            ),
            Dispatchers.IO,
        )
        LyricsHostApi.setUp(
            messenger,
            LyricsBridge(audioPermission, lyricsReader, lyricsFolderGrants, lyricsFolderPicker),
        )
        // Sound engine (milestone 3).
        val sound = SoundBridge(
            SoundEngine.inThisProcess(applicationContext),
            SoundEvents(messenger),
            SongLoudnessStore.inThisProcess(applicationContext),
            SongTempoStore.of(applicationContext),
            Media3ReplayGainReader(applicationContext),
            AnalysisJobRepository.get(applicationContext).state,
        )
        SoundHostApi.setUp(messenger, sound)
        soundBridge = sound
        val effects = EffectsBridge(SoundEngine.inThisProcess(applicationContext), EffectsEvents(messenger))
        EffectsHostApi.setUp(messenger, effects)
        effectsBridge = effects
        // Android Auto and Bluetooth auto-play (milestone 6).
        CarHostApi.setUp(
            messenger,
            CarBridge(CarLibraryStore.inThisProcess(applicationContext), BluetoothAutoPlaySetting(applicationContext)),
        )
        // Settings › Playback: fades, gapless, skip silence, call and headphone choices.
        PlaybackSettingsHostApi.setUp(messenger, PlaybackSettingsBridge(PlaybackChoicesStore.inThisProcess(applicationContext)))
        // Tag editor (milestone 4): TagLib writes through a checked copy of each file.
        TagEditorHostApi.setUp(messenger, tagEditorBridge())
        // Trim song: cut silence off a song's ends, saved in place through a checked copy.
        val trim = trimBridge(TrimEvents(messenger))
        TrimHostApi.setUp(messenger, trim)
        trimBridge = trim
        // Chords to play along. The jobs belong to the process and go on without this screen.
        val chords = ChordBridge(ChordWork.jobs(applicationContext), ChordEvents(messenger))
        ChordHostApi.setUp(messenger, chords)
        chordBridge = chords
        val libraryChords = LibraryChordsBridge(applicationContext, LibraryChordsEvents(messenger))
        LibraryChordsHostApi.setUp(messenger, libraryChords)
        libraryChordsBridge = libraryChords
        // Songs the app's end broke during a tag save or a trim.
        SongRescueHostApi.setUp(
            messenger,
            SongRescueBridge(
                songWrite,
                tagWriteAccess,
                MediaRescan(applicationContext),
                TellAppFirst(PlayingFileHoldLink.inThisProcess, tell = SongRescueEvents(messenger)::onBeforePutBack),
            ),
        )
        // Export: a playlist and its songs in one zip.
        val songZip = songZipBridge(SongZipEvents(messenger))
        SongZipHostApi.setUp(messenger, songZip)
        songZipBridge = songZip
        // Save as a song file. The save belongs to the process and goes on without this screen.
        val songFile = SongFileBridge.create(applicationContext, SongFileEvents(messenger))
        SongFileHostApi.setUp(messenger, songFile)
        songFileBridge = songFile
        val contrast = ContrastBridge(HighContrastText(applicationContext.contentResolver), ContrastEvents(messenger))
        ContrastHostApi.setUp(messenger, contrast)
        contrastBridge = contrast
        TimeToActHostApi.setUp(messenger, TimeToActBridge(applicationContext))
        AppLanguageHostApi.setUp(messenger, AppLanguageBridge(applicationContext))
        FrameRateHostApi.setUp(messenger, FrameRateBridge(highFrameRateWish()))
        // Delete songs: files go to Android's trash and back (Undo).
        SongTrashHostApi.setUp(
            messenger,
            SongTrashBridge(SongTrash(trashStore, Build.VERSION.SDK_INT), MediaManagement(this)),
        )
    }

    private fun highFrameRateWish() = HighFrameRateWish(
        sdk = Build.VERSION.SDK_INT,
        mainThread = Handler(Looper.getMainLooper()),
        highestRate = { flutterSurface?.display?.supportedModes?.maxOfOrNull { it.refreshRate } },
        surface = { flutterSurface?.holder?.surface },
    )

    private fun tagEditorBridge(): TagEditorBridge {
        val tagLib = TagLibTagWriter()
        val workDir = File(cacheDir, "tag-edit")
        val safeWrite = SafeTagWrite(
            songFiles,
            tagLib,
            MediaExtractorAudioReader(),
            songWrite,
            workDir,
            PlayingFileHoldLink.inThisProcess,
        ) { cacheDir.usableSpace }
        val pictureFiles = PictureFiles(File(cacheDir, "tag-pictures"))
        thread(name = "tag-picture-leftovers") { pictureFiles.deleteLeftovers() }
        return TagEditorBridge(
            applicationContext.contentResolver,
            songFiles,
            tagLib,
            safeWrite,
            tagWriteAccess,
            MediaRescan(applicationContext),
            pictureFiles,
            coverPicker = coverPicker,
            readDir = File(cacheDir, "tag-read"),
        )
    }

    private fun songZipBridge(events: SongZipEvents): SongZipBridge {
        val resolver = applicationContext.contentResolver
        val unfinished = UnfinishedZip(applicationContext)
        return SongZipBridge(resolver, SongZipExport(ZipFiles(resolver), unfinished), unfinished, events)
    }

    private fun trimBridge(events: TrimEvents): TrimBridge {
        val resolver = applicationContext.contentResolver
        val audio = DecoderTrimAudio(AudioDecoder(applicationContext), PartDecoder(applicationContext))
        val mp4 = Mp4AudioCutter(applicationContext, TagLibTagWriter())
        val safeTrim = SafeTrim(
            songFiles,
            { extension -> TrimFileTypes.cutterFor(extension, mp4) },
            audio,
            songWrite,
            File(cacheDir, "trim"),
            TellAppFirst(PlayingFileHoldLink.inThisProcess, tell = events::onBeforeWrite),
        ) { cacheDir.usableSpace }
        return TrimBridge(resolver, audio, safeTrim, tagWriteAccess, MediaRescan(applicationContext), events, ::setGestureExclusion) {
            listener -> TrimPreview(applicationContext, listener)
        }
    }

    /** Inside [area] a swipe from the screen's side belongs to the app, not to Android's Back. */
    private fun setGestureExclusion(area: Rect) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        window.decorView.systemGestureExclusionRects = if (area.isEmpty) emptyList() else listOf(area)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        LibraryHostApi.setUp(messenger, null)
        PlayerHostApi.setUp(messenger, null)
        SleepTimerHostApi.setUp(messenger, null)
        SystemHostApi.setUp(messenger, null)
        BackupFolderHostApi.setUp(messenger, null)
        PickedFileHostApi.setUp(messenger, null)
        AutomaticBackupHostApi.setUp(messenger, null)
        BackgroundBackupGate.inThisProcess.onScreenEngineStopped()
        AnalysisHostApi.setUp(messenger, null)
        BatteryHostApi.setUp(messenger, null)
        LyricsHostApi.setUp(messenger, null)
        SoundHostApi.setUp(messenger, null)
        CarHostApi.setUp(messenger, null)
        soundBridge?.release()
        soundBridge = null
        effectsBridge?.release()
        effectsBridge = null
        TagEditorHostApi.setUp(messenger, null)
        SongTrashHostApi.setUp(messenger, null)
        SongRescueHostApi.setUp(messenger, null)
        ChordHostApi.setUp(messenger, null)
        chordBridge?.close()
        chordBridge = null
        LibraryChordsHostApi.setUp(messenger, null)
        libraryChordsBridge?.close()
        libraryChordsBridge = null
        TrimHostApi.setUp(messenger, null)
        trimBridge?.release()
        trimBridge = null
        SongZipHostApi.setUp(messenger, null)
        songZipBridge?.release()
        songZipBridge = null
        SongFileHostApi.setUp(messenger, null)
        songFileBridge?.close()
        songFileBridge = null
        ContrastHostApi.setUp(messenger, null)
        contrastBridge?.release()
        contrastBridge = null
        TimeToActHostApi.setUp(messenger, null)
        AppLanguageHostApi.setUp(messenger, null)
        FrameRateHostApi.setUp(messenger, null)
        QueueEditHostApi.setUp(messenger, null)
        analysisBridge?.release()
        analysisBridge = null
        // Releasing the controller does not stop playback: the service keeps the player.
        playerBridge?.release()
        playerBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (!audioPermission.onRequestPermissionsResult(requestCode)) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }

    // FlutterActivity is a plain Activity, so the ActivityResult API is not available.
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val handled = exportFolderPicker.onActivityResult(requestCode, resultCode, data) ||
            lyricsFolderPicker.onActivityResult(requestCode, resultCode, data) ||
            tagWriteAccess.onActivityResult(requestCode, resultCode) ||
            coverPicker.onActivityResult(requestCode, resultCode, data) ||
            trashStore.onActivityResult(requestCode, resultCode)
        if (!handled) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
