package dev.musicplayer.music_player.bridge.setup

import android.app.Activity
import android.content.Context
import android.graphics.Rect
import android.os.Build
import android.os.storage.StorageManager
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsRepository
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.bridge.BridgeConnections
import dev.musicplayer.music_player.bridge.ClosingTurn
import dev.musicplayer.music_player.bridge.SongFileBridge
import dev.musicplayer.music_player.bridge.SongFileEvents
import dev.musicplayer.music_player.bridge.SongFileHostApi
import dev.musicplayer.music_player.bridge.SongRescueBridge
import dev.musicplayer.music_player.bridge.SongRescueEvents
import dev.musicplayer.music_player.bridge.SongRescueHostApi
import dev.musicplayer.music_player.bridge.SongTrashBridge
import dev.musicplayer.music_player.bridge.SongTrashHostApi
import dev.musicplayer.music_player.bridge.SongZipBridge
import dev.musicplayer.music_player.bridge.SongZipEvents
import dev.musicplayer.music_player.bridge.SongZipHostApi
import dev.musicplayer.music_player.bridge.TagEditorBridge
import dev.musicplayer.music_player.bridge.TagEditorHostApi
import dev.musicplayer.music_player.bridge.TrimBridge
import dev.musicplayer.music_player.bridge.TrimEvents
import dev.musicplayer.music_player.bridge.TrimHostApi
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.playback.PlayingFileHoldLink
import dev.musicplayer.music_player.songwrite.MediaStoreRescuedSongs
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.songwrite.TellAppFirst
import dev.musicplayer.music_player.songwrite.TellSongWork
import dev.musicplayer.music_player.tageditor.CoverPicker
import dev.musicplayer.music_player.tageditor.MediaExtractorAudioReader
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.tageditor.PictureFiles
import dev.musicplayer.music_player.tageditor.SafeTagWrite
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import dev.musicplayer.music_player.trash.MediaManagement
import dev.musicplayer.music_player.trash.MediaStoreTrashStore
import dev.musicplayer.music_player.trash.SongTrash
import dev.musicplayer.music_player.trim.DecoderTrimAudio
import dev.musicplayer.music_player.trim.Mp4AudioCutter
import dev.musicplayer.music_player.trim.PartDecoder
import dev.musicplayer.music_player.trim.SafeTrim
import dev.musicplayer.music_player.trim.TrimFileTypes
import dev.musicplayer.music_player.trim.TrimPreview
import dev.musicplayer.music_player.zip.SongZipExport
import dev.musicplayer.music_player.zip.UnfinishedZip
import dev.musicplayer.music_player.zip.ZipFiles
import io.flutter.plugin.common.BinaryMessenger
import java.io.File
import kotlin.concurrent.thread

/** What changes, copies or deletes the song files themselves. */
class SongFileBridges(
    private val activity: Activity,
    private val messenger: BinaryMessenger,
    private val connections: BridgeConnections,
    private val tagWriteAccess: TagWriteAccess,
) {
    private val context: Context = activity.applicationContext
    private val cacheDir: File = activity.cacheDir
    private val songFiles by lazy {
        MediaStoreSongFileStore(context.contentResolver, activity.getSystemService(StorageManager::class.java))
    }
    private val songWrite by lazy {
        SafeSongWrite(
            songFiles,
            SongWriteNotes(File(activity.noBackupFilesDir, "song-writes")),
            MediaStoreRescuedSongs(context.contentResolver),
            canSeeSongs = { AudioPermission.isGranted(context) },
        )
    }

    /** The player, and all work that reads whole songs. */
    private val songUsers by lazy {
        TellSongWork(PlayingFileHoldLink.inThisProcess) { mediaStoreId ->
            val ids = listOf(mediaStoreId)
            ChordWork.jobs(context).songFilesChanged(ids)
            // What another sound means for finished results, the app says after the write.
            LibraryChordsRepository.get(context).songFilesChanged(ids, isSoundSame = true)
            AnalysisJobRepository.get(context).songFilesChanged(ids, isSoundSame = true)
        }
    }

    /** Tag editor (milestone 4): TagLib writes through a checked copy of each file. */
    fun connectTagEditor(coverPicker: CoverPicker) {
        TagEditorHostApi.setUp(messenger, tagEditorBridge(coverPicker))
        connections.add(ClosingTurn.TAG_EDITOR) { TagEditorHostApi.setUp(messenger, null) }
    }

    /** Trim song: cut silence off a song's ends, saved in place through a checked copy. */
    fun connectTrim(setGestureExclusion: (Rect) -> Unit) {
        val trim = trimBridge(TrimEvents(messenger), setGestureExclusion)
        TrimHostApi.setUp(messenger, trim)
        connections.add(ClosingTurn.TRIM, release = trim::release) { TrimHostApi.setUp(messenger, null) }
    }

    fun connectRescueAndExport() {
        // Songs the app's end broke during a tag save or a trim.
        SongRescueHostApi.setUp(
            messenger,
            SongRescueBridge(
                songWrite,
                tagWriteAccess,
                MediaRescan(context),
                TellAppFirst(songUsers, tell = SongRescueEvents(messenger)::onBeforePutBack),
            ),
        )
        connections.add(ClosingTurn.SONG_RESCUE) { SongRescueHostApi.setUp(messenger, null) }
        // Export: a playlist and its songs in one zip.
        val songZip = songZipBridge(SongZipEvents(messenger))
        SongZipHostApi.setUp(messenger, songZip)
        connections.add(release = songZip::release) { SongZipHostApi.setUp(messenger, null) }
        // Save as a song file. The save belongs to the process and goes on without this screen.
        val songFile = SongFileBridge.create(context, SongFileEvents(messenger))
        SongFileHostApi.setUp(messenger, songFile)
        connections.add(release = songFile::close) { SongFileHostApi.setUp(messenger, null) }
    }

    /** Delete songs: files go to Android's trash and back (Undo). */
    fun connectTrash(trashStore: MediaStoreTrashStore) {
        SongTrashHostApi.setUp(
            messenger,
            SongTrashBridge(SongTrash(trashStore, Build.VERSION.SDK_INT), MediaManagement(activity)),
        )
        connections.add(ClosingTurn.SONG_TRASH) { SongTrashHostApi.setUp(messenger, null) }
    }

    private fun tagEditorBridge(coverPicker: CoverPicker): TagEditorBridge {
        val tagLib = TagLibTagWriter()
        val workDir = File(cacheDir, "tag-edit")
        val safeWrite = SafeTagWrite(
            songFiles,
            tagLib,
            MediaExtractorAudioReader(),
            songWrite,
            workDir,
            songUsers,
        ) { cacheDir.usableSpace }
        val pictureFiles = PictureFiles(File(cacheDir, "tag-pictures"))
        thread(name = "tag-picture-leftovers") { pictureFiles.deleteLeftovers() }
        return TagEditorBridge(
            context.contentResolver,
            songFiles,
            tagLib,
            safeWrite,
            tagWriteAccess,
            MediaRescan(context),
            pictureFiles,
            coverPicker = coverPicker,
            readDir = File(cacheDir, "tag-read"),
        )
    }

    private fun songZipBridge(events: SongZipEvents): SongZipBridge {
        val resolver = context.contentResolver
        val unfinished = UnfinishedZip(context)
        return SongZipBridge(resolver, SongZipExport(ZipFiles(resolver), unfinished), unfinished, events)
    }

    private fun trimBridge(events: TrimEvents, setGestureExclusion: (Rect) -> Unit): TrimBridge {
        val resolver = context.contentResolver
        val audio = DecoderTrimAudio(AudioDecoder(context), PartDecoder(context))
        val mp4 = Mp4AudioCutter(context, TagLibTagWriter())
        val safeTrim = SafeTrim(
            songFiles,
            { extension -> TrimFileTypes.cutterFor(extension, mp4) },
            audio,
            songWrite,
            File(cacheDir, "trim"),
            TellAppFirst(songUsers, tell = events::onBeforeWrite),
        ) { cacheDir.usableSpace }
        return TrimBridge(resolver, audio, safeTrim, tagWriteAccess, MediaRescan(context), events, setGestureExclusion) {
            listener -> TrimPreview(context, listener)
        }
    }
}
