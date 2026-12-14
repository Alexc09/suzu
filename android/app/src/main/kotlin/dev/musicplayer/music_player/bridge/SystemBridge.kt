package dev.musicplayer.music_player.bridge

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import dev.musicplayer.music_player.system.ExportFileNames
import dev.musicplayer.music_player.system.ExportFolderPicker
import dev.musicplayer.music_player.system.ExportFolderUnavailableException
import dev.musicplayer.music_player.system.ExportFolderWriter
import dev.musicplayer.music_player.system.ExportWriteFailedException
import dev.musicplayer.music_player.system.InvalidFileNameException
import dev.musicplayer.music_player.system.NamedText
import dev.musicplayer.music_player.system.PickerBusyException
import dev.musicplayer.music_player.system.StartScreenStyles
import dev.musicplayer.music_player.system.TextFileSharer
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Flutter's system calls: app settings, export folder, saving and sharing files, start screen. */
class SystemBridge(
    private val activity: Activity,
    private val picker: ExportFolderPicker,
    private val writer: ExportFolderWriter,
    private val sharer: TextFileSharer,
) : SystemHostApi {

    override suspend fun openAppSettings() {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts(PACKAGE_SCHEME, activity.packageName, null),
        )
        activity.startActivity(intent)
    }

    override suspend fun pickExportFolder(initialRelativePath: String?): ExportFolder? {
        val treeUri = try {
            picker.pick(initialRelativePath)
        } catch (e: PickerBusyException) {
            throw BridgeError(PICKER_BUSY_CODE, e.message, null)
        } ?: return null
        val folder = withContext(Dispatchers.IO) { writer.describe(treeUri) }
        return ExportFolder(
            treeUri = folder.treeUri.toString(),
            storageRoot = folder.storageRoot,
            relativePath = folder.relativePath,
            label = folder.label,
        )
    }

    override suspend fun saveTextFiles(treeUri: String, files: List<TextFile>): SaveTextFilesResult {
        val namedFiles = sanitised(files)
        val savedFileNames = asBridgeErrors {
            withContext(Dispatchers.IO) { writer.save(Uri.parse(treeUri), namedFiles) }
        }
        return SaveTextFilesResult(savedFileNames)
    }

    override suspend fun shareTextFiles(files: List<TextFile>) {
        val namedFiles = sanitised(files)
        if (namedFiles.isEmpty()) throw BridgeError(INVALID_FILE_NAME_CODE, "There are no files to share", null)
        val fileUris = asBridgeErrors { withContext(Dispatchers.IO) { sharer.writeToShareFolder(namedFiles) } }
        sharer.openShareSheet(fileUris)
    }

    override fun setStartScreenTheme(appTheme: String) {
        val style = StartScreenStyles.forAppTheme(appTheme)
        // Android 12 has no way to choose; it keeps the manifest's LaunchTheme (values-v31).
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        activity.splashScreen.setSplashScreenTheme(style)
    }

    private fun sanitised(files: List<TextFile>): List<NamedText> {
        val fileNames = try {
            ExportFileNames.sanitiseAll(files.map { it.fileName })
        } catch (e: InvalidFileNameException) {
            throw BridgeError(INVALID_FILE_NAME_CODE, e.message, null)
        }
        return files.zip(fileNames) { file, name -> NamedText(name, file.utf8Text) }
    }

    private suspend fun <T> asBridgeErrors(write: suspend () -> T): T =
        try {
            write()
        } catch (e: ExportFolderUnavailableException) {
            throw BridgeError(FOLDER_UNAVAILABLE_CODE, e.message, emptyList<String>())
        } catch (e: ExportWriteFailedException) {
            throw BridgeError(WRITE_FAILED_CODE, e.message, e.savedFileNames)
        }

    companion object {
        private const val PACKAGE_SCHEME = "package"

        // Error codes the Dart side turns into FileExportException (or StateError for a busy
        // picker). The details of a write error list the files saved before it failed.
        const val PICKER_BUSY_CODE = "picker-busy"
        const val INVALID_FILE_NAME_CODE = "invalid-file-name"
        const val FOLDER_UNAVAILABLE_CODE = "export-folder-unavailable"
        const val WRITE_FAILED_CODE = "export-write-failed"
    }
}
