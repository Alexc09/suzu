package dev.musicplayer.music_player.bridge

import android.content.ContentUris
import android.os.Build
import android.provider.MediaStore
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.lyrics.LyricsFolderGrants
import dev.musicplayer.music_player.lyrics.LyricsFolderPicker
import dev.musicplayer.music_player.lyrics.SongLyricsReader
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Flutter's lyrics calls: a song's `.lrc` file and tag lyrics, and access to `.lrc` files. */
class LyricsBridge(
    private val audioPermission: AudioPermission,
    private val reader: SongLyricsReader,
    private val grants: LyricsFolderGrants,
    private val picker: LyricsFolderPicker,
) : LyricsHostApi {

    override suspend fun readLyrics(mediaStoreId: Long, path: String): SongLyricsFound {
        val songUri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
        val lyrics = reader.read(songUri, path)
        return SongLyricsFound(
            lrcFileText = lyrics.lrcFileText,
            embeddedText = lyrics.embedded.text,
            embeddedTimedLines = lyrics.embedded.timedLines?.map { LyricsTimedLine(it.startMs, it.text) },
        )
    }

    override suspend fun canReadLyricsFiles(): Boolean =
        canReadFilesDirectly() || withContext(Dispatchers.IO) { grants.hasLyricsFolder() }

    override suspend fun requestLyricsFilesAccess(): Boolean =
        try {
            picker.pick()
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        }

    // Up to Android 9 the storage permission covers every file. Android 10 hides other apps'
    // non-media files and has no subtitle media type (MEDIA_TYPE_SUBTITLE came in Android 11), so
    // only a picked folder works there. From Android 11 the media store counts `.lrc` as a
    // subtitle file (`application/lrc`), which the music permission may read: checked on Android
    // 16, where a `.txt` file next to it stays hidden and the `.lrc` file is hidden again once the
    // permission is taken back. Android 10 to 15 were not checked on a device.
    private fun canReadFilesDirectly(): Boolean =
        Build.VERSION.SDK_INT != Build.VERSION_CODES.Q && audioPermission.isGranted()
}
