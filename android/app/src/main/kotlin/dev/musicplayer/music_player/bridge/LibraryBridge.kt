package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.library.MediaStoreScanner
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Flutter's library calls. MediaStore and file work runs on the IO dispatcher. */
class LibraryBridge(
    private val permission: AudioPermission,
    private val scanner: MediaStoreScanner,
    private val artworkLoader: ArtworkLoader,
) : LibraryHostApi {

    override fun hasAudioPermission(): Boolean = permission.isGranted()

    override suspend fun requestAudioPermission(): Boolean = permission.request()

    override suspend fun requestNotificationPermission(): Boolean =
        permission.requestNotifications()

    override suspend fun listMusicFolders(): List<MusicFolder> {
        requirePermission()
        return withContext(Dispatchers.IO) { scanner.listMusicFolders() }
    }

    override suspend fun scanSongs(folderPaths: List<String>): List<SongRecord> {
        requirePermission()
        return withContext(Dispatchers.IO) { scanner.scanSongs(folderPaths) }
    }

    override suspend fun loadArtwork(mediaStoreId: Long, sizePx: Long): ByteArray? {
        requirePermission()
        return withContext(Dispatchers.IO) { artworkLoader.load(mediaStoreId, sizePx.toInt()) }
    }

    /** Without the permission MediaStore quietly returns nothing, which would look like an empty library. */
    private fun requirePermission() {
        if (!permission.isGranted()) {
            throw BridgeError(PERMISSION_DENIED_CODE, "The audio permission is not granted", null)
        }
    }

    companion object {
        /** Error code the Dart side turns into AudioPermissionDeniedException. */
        const val PERMISSION_DENIED_CODE = "permission-denied"
    }
}
