package dev.musicplayer.music_player.bridge

import android.net.Uri
import dev.musicplayer.music_player.system.BackupFolderFiles
import dev.musicplayer.music_player.system.ExportFileNames
import dev.musicplayer.music_player.system.ExportFolderUnavailableException
import dev.musicplayer.music_player.system.ExportWriteFailedException
import dev.musicplayer.music_player.system.FolderFileNotFoundException
import dev.musicplayer.music_player.system.FolderFileReadFailedException
import dev.musicplayer.music_player.system.InvalidFileNameException
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/** Flutter's backup folder calls: write, list, copy out and delete files in a picked folder. */
class BackupFolderBridge(
    private val files: BackupFolderFiles,
    private val ioDispatcher: CoroutineDispatcher = Dispatchers.IO,
) : BackupFolderHostApi {

    override suspend fun writeFile(treeUri: String, fileName: String, bytes: ByteArray): String {
        val name = sanitised(fileName)
        return onIo { files.write(Uri.parse(treeUri), name, bytes) }
    }

    override suspend fun writeFileFrom(treeUri: String, fileName: String, sourcePath: String): String {
        val name = sanitised(fileName)
        return onIo { files.write(Uri.parse(treeUri), name, File(sourcePath)) }
    }

    override suspend fun listFiles(treeUri: String): List<FolderFileInfo> =
        onIo { files.list(Uri.parse(treeUri)) }
            .map { FolderFileInfo(name = it.name, sizeBytes = it.sizeBytes, modifiedAtMs = it.modifiedAtMs) }

    override suspend fun copyFile(treeUri: String, fileName: String, maxBytes: Long): String? =
        onIo { files.copy(Uri.parse(treeUri), fileName, maxBytes) }?.path

    override suspend fun deleteFile(treeUri: String, fileName: String) =
        onIo { files.delete(Uri.parse(treeUri), fileName) }

    private fun sanitised(fileName: String): String =
        try {
            ExportFileNames.sanitise(fileName)
        } catch (e: InvalidFileNameException) {
            throw BridgeError(INVALID_FILE_NAME_CODE, e.message, null)
        }

    private suspend fun <T> onIo(call: () -> T): T =
        try {
            withContext(ioDispatcher) { call() }
        } catch (e: ExportFolderUnavailableException) {
            throw BridgeError(FOLDER_UNAVAILABLE_CODE, e.message, null)
        } catch (e: ExportWriteFailedException) {
            throw BridgeError(WRITE_FAILED_CODE, e.message, null)
        } catch (e: FolderFileNotFoundException) {
            throw BridgeError(FILE_NOT_FOUND_CODE, e.message, null)
        } catch (e: FolderFileReadFailedException) {
            throw BridgeError(phoneFullCodeOr(READ_FAILED_CODE, e), e.message, null)
        }

    companion object {
        // Error codes the Dart side turns into BackupFolderException (lib/platform/backup_folder_service.dart).
        const val INVALID_FILE_NAME_CODE = "invalid-file-name"
        const val FOLDER_UNAVAILABLE_CODE = "backup-folder-unavailable"
        const val WRITE_FAILED_CODE = "backup-write-failed"
        const val FILE_NOT_FOUND_CODE = "backup-file-not-found"
        const val READ_FAILED_CODE = "backup-read-failed"
    }
}
