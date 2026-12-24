package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.library.MediaStoreScanner
import dev.musicplayer.music_player.library.MusicPlacePath
import dev.musicplayer.music_player.openfile.OpenedFiles
import dev.musicplayer.music_player.playback.CoverVersions
import dev.musicplayer.music_player.system.ExportFolderPicker
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Flutter's library calls. MediaStore and file work runs on the IO dispatcher. */
class LibraryBridge(
    private val permission: AudioPermission,
    private val scanner: MediaStoreScanner,
    private val artworkLoader: ArtworkLoader,
    private val folderPicker: ExportFolderPicker,
) : LibraryHostApi {

    override fun hasAudioPermission(): Boolean = permission.isGranted()

    override suspend fun requestAudioPermission(): Boolean = permission.request()

    override fun isAudioPermissionBlocked(): Boolean = permission.isBlocked()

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

    override suspend fun pickMusicPlace(): String? {
        val treeUri = try {
            folderPicker.pick(initialRelativePath = null, keepAccess = false)
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        } ?: return null
        return MusicPlacePath.relativePathOf(treeUri)
            ?: throw BridgeError(FOLDER_NOT_SUPPORTED_CODE, "That folder can't be used as a music place", null)
    }

    override suspend fun loadArtwork(mediaStoreId: Long, sizePx: Long): ByteArray? {
        // A file opened from another app is readable without it.
        if (!OpenedFiles.isOpenedFile(mediaStoreId)) requirePermission()
        return withContext(coverReads) { artworkLoader.load(mediaStoreId, sizePx.toInt()) }
    }

    override fun coversChanged(mediaStoreIds: List<Long>) =
        CoverVersions.inThisProcess.onCoversChanged(mediaStoreIds)

    /** Without the permission MediaStore quietly returns nothing, which would look like an empty library. */
    private fun requirePermission() {
        if (!permission.isGranted()) {
            throw BridgeError(PERMISSION_DENIED_CODE, "The audio permission is not granted", null)
        }
    }

    companion object {
        /** Each cover being read holds the whole picture and its bitmap, about 5 MB. */
        private const val COVERS_AT_ONCE = 4

        /** One for the process, so a new activity shares the places. Other IO calls don't wait for it. */
        private val coverReads = Dispatchers.IO.limitedParallelism(COVERS_AT_ONCE)

        /** Error code the Dart side turns into AudioPermissionDeniedException. */
        const val PERMISSION_DENIED_CODE = "permission-denied"

        /** The picked folder has no path on phone storage or an SD card (a cloud drive, a whole volume). */
        const val FOLDER_NOT_SUPPORTED_CODE = "folder-not-supported"
    }
}
