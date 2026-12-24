package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.os.ParcelFileDescriptor
import android.os.StatFs
import android.provider.DocumentsContract
import android.system.ErrnoException
import android.system.Os
import dev.musicplayer.music_player.system.ExportFolderPaths
import java.io.File
import java.io.IOException

/** [freeBytes] is null when the storage does not say. [problem] is NO_SPACE, TOO_LARGE or null. */
data class SongFileRoomCheck(val neededBytes: Long, val freeBytes: Long?, val problem: SongFileProblem?)

/**
 * Whether a song file fits. The file is written twice: whole in the app's own folder, then as a copy
 * in the folder it goes to. [freeBytesIn] and [mounts] read the phone; tests pass their own.
 */
class SongFileRoom(
    private val privateFolder: File,
    private val freeBytesIn: (File) -> Long? = ::readFreeBytes,
    private val mounts: () -> String = { File(MOUNTS).readText() },
) {
    /** For a file of about [expectedBytes] in the picked folder, or in Music/Suzu for null. */
    fun check(expectedBytes: Long, treeUri: Uri?): SongFileRoomCheck {
        val cardId = treeUri?.let(::cardIdOf)
        val isOnPhoneStorage = treeUri == null || isPhoneStorage(treeUri)
        val filesOnOneStorage = if (isOnPhoneStorage) 2 else 1
        val neededBytes = filesOnOneStorage * expectedBytes + SPARE_BYTES
        val phoneFreeBytes = freeBytesIn(privateFolder.parentFile ?: privateFolder)
        val cardFreeBytes = cardId?.let { freeBytesIn(File(STORAGE, it)) }
        val freeBytes = listOfNotNull(phoneFreeBytes, cardFreeBytes).minOrNull()
        val problem = when {
            cardId != null && expectedBytes > MAX_FAT_FILE_BYTES && isFat(cardId) -> SongFileProblem.TOO_LARGE
            freeBytes != null && freeBytes < neededBytes -> SongFileProblem.NO_SPACE
            else -> null
        }
        return SongFileRoomCheck(neededBytes, freeBytes, problem)
    }

    private fun isPhoneStorage(treeUri: Uri): Boolean =
        treeUri.authority == DOWNLOADS_AUTHORITY || storageRootOf(treeUri) in PHONE_STORAGE_ROOTS

    /** The id of the SD card or USB stick that holds the folder; null for any other place. */
    private fun cardIdOf(treeUri: Uri): String? = storageRootOf(treeUri)?.takeIf { it !in PHONE_STORAGE_ROOTS }

    private fun storageRootOf(treeUri: Uri): String? =
        ExportFolderPaths.locationOf(treeUri.authority, DocumentsContract.getTreeDocumentId(treeUri)).storageRoot

    /** False when Android does not show how the card is formatted; then the copy itself finds out. */
    private fun isFat(cardId: String): Boolean {
        val lines = try {
            mounts().lines()
        } catch (e: IOException) {
            return false
        }
        return lines.map { it.split(' ') }.any { it.size > 2 && it[1].endsWith("/$cardId") && it[2] == FAT }
    }

    companion object {
        /** FAT32, the format of cards up to 32 GB, holds no file of 4 GB or more. */
        const val MAX_FAT_FILE_BYTES = 4L * 1024 * 1024 * 1024 - 1

        /** Left free, as a phone without any room stops working well, and the size is an estimate. */
        const val SPARE_BYTES = 16L * 1024 * 1024

        private const val FAT = "vfat"
        private const val MOUNTS = "/proc/self/mounts"
        private const val STORAGE = "/storage"
        private const val DOWNLOADS_AUTHORITY = "com.android.providers.downloads.documents"

        /** "home" is how the folder picker names the Documents folder. */
        private val PHONE_STORAGE_ROOTS = setOf(ExportFolderPaths.PRIMARY_STORAGE_ROOT, "home")

        private fun readFreeBytes(folder: File): Long? =
            try {
                StatFs(folder.path).availableBytes
            } catch (e: IllegalArgumentException) {
                // Not a folder this app can look at.
                null
            }

        /** The free room where an open file is; null for a cloud folder, which has no size. */
        fun freeBytesOf(file: ParcelFileDescriptor): Long? =
            try {
                Os.fstatvfs(file.fileDescriptor).let { it.f_bavail * it.f_frsize }
            } catch (e: ErrnoException) {
                null
            }
    }
}
