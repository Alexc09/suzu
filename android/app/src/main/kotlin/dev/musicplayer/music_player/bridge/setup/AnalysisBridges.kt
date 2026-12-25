package dev.musicplayer.music_player.bridge.setup

import android.content.Context
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.bridge.AnalysisBridge
import dev.musicplayer.music_player.bridge.AnalysisEvents
import dev.musicplayer.music_player.bridge.AnalysisHostApi
import dev.musicplayer.music_player.bridge.BridgeConnections
import dev.musicplayer.music_player.bridge.ChordBridge
import dev.musicplayer.music_player.bridge.ChordEvents
import dev.musicplayer.music_player.bridge.ChordHostApi
import dev.musicplayer.music_player.bridge.ClosingTurn
import dev.musicplayer.music_player.bridge.LibraryChordsBridge
import dev.musicplayer.music_player.bridge.LibraryChordsEvents
import dev.musicplayer.music_player.bridge.LibraryChordsHostApi
import dev.musicplayer.music_player.bridge.LyricsBridge
import dev.musicplayer.music_player.bridge.LyricsHostApi
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.lyrics.DirectLrcFileSource
import dev.musicplayer.music_player.lyrics.LyricsFolderGrants
import dev.musicplayer.music_player.lyrics.LyricsFolderPicker
import dev.musicplayer.music_player.lyrics.Media3EmbeddedLyricsReader
import dev.musicplayer.music_player.lyrics.PickedFolderLrcFileSource
import dev.musicplayer.music_player.lyrics.SongLyricsReader
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.Dispatchers

/** What the app finds out about a song: its analysis, its lyrics and its chords. */
class AnalysisBridges(
    private val context: Context,
    private val messenger: BinaryMessenger,
    private val connections: BridgeConnections,
    private val audioPermission: AudioPermission,
) {
    fun connectAnalysis() {
        val analysis = AnalysisBridge(context, audioPermission, AnalysisEvents(messenger))
        AnalysisHostApi.setUp(messenger, analysis)
        connections.add(ClosingTurn.FIRST, releaseTurn = ClosingTurn.ANALYSIS_RELEASE, release = analysis::release) {
            AnalysisHostApi.setUp(messenger, null)
        }
    }

    /**
     * Lyrics on the phone (milestone 5). The path is tried first; a folder the user picked covers phones where the music
     * permission cannot see `.lrc` files (Android 10).
     */
    fun connectLyrics(folderGrants: LyricsFolderGrants, folderPicker: LyricsFolderPicker) {
        val reader = SongLyricsReader(
            Media3EmbeddedLyricsReader(context),
            listOf(DirectLrcFileSource(), PickedFolderLrcFileSource(context.contentResolver, folderGrants)),
            Dispatchers.IO,
        )
        LyricsHostApi.setUp(messenger, LyricsBridge(audioPermission, reader, folderGrants, folderPicker))
        connections.add(ClosingTurn.FIRST) { LyricsHostApi.setUp(messenger, null) }
    }

    /** Chords to play along. The jobs belong to the process and go on without this screen. */
    fun connectChords() {
        val chords = ChordBridge(ChordWork.jobs(context), ChordEvents(messenger))
        ChordHostApi.setUp(messenger, chords)
        connections.add(ClosingTurn.CHORDS, release = chords::close) { ChordHostApi.setUp(messenger, null) }
        val libraryChords = LibraryChordsBridge(context, LibraryChordsEvents(messenger))
        LibraryChordsHostApi.setUp(messenger, libraryChords)
        connections.add(ClosingTurn.CHORDS, release = libraryChords::close) {
            LibraryChordsHostApi.setUp(messenger, null)
        }
    }
}
