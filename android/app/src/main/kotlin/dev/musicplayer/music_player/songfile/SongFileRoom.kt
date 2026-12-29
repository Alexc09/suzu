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

/**
 * [neededBytes] and [freeBytes] are of the storage with the least room to spare; [freeBytes] is null
 * when no storage says. [problem] is NO_SPACE, TOO_LARGE or null.
 */
data class SongFileRoomCheck(val neededBytes: Long, val freeBytes: Long?, val problem: SongFileProblem?)

/**
 * Whether a song file fits. The phone holds it twice for a while, also when it goes to a card: once in
 * the app's own folder, and once as the copy that gets the tags or, later, as the one in the folder on
 * the phone. A card holds it once. [freeBytesIn] and [mounts] read the phone; tests pass their own.
 */
class SongFileRoom(
    private val privateFolder: File,
    private val freeBytesIn: (File) -> Long? = ::readFreeBytes,
    private val mounts: () -> String = { File(MOUNTS).readText() },
) {
    /** For a file of about [expectedBytes] in the picked folder, or in Music/Suzu for null. */
    fun check(expectedBytes: Long, treeUri: Uri?): SongFileRoomCheck {
        val cardId = treeUri?.let(::cardIdOf)
        val phone = Room(
            neededBytes = 2 * expectedBytes + SPARE_BYTES,
            freeBytes = freeBytesIn(privateFolder.parentFile ?: privateFolder),
        )
        val card = cardId?.let { Room(expectedBytes + SPARE_BYTES, freeBytesIn(File(STORAGE, it))) }
        val tightest = listOfNotNull(phone, card).filter { it.freeBytes != null }.minByOrNull { it.leftBytes } ?: phone
        return answer(tightest, expectedBytes, cardId)
    }

    /** For a file that is written straight into the picked folder, so its storage holds it once and no other does. */
    fun checkWrittenOnce(expectedBytes: Long, treeUri: Uri): SongFileRoomCheck {
        val cardId = cardIdOf(treeUri)
        val isOnPhone = cardId == null && (storageRootOf(treeUri) != null || treeUri.authority == DOWNLOADS_AUTHORITY)
        val freeBytes = when {
            cardId != null -> freeBytesIn(File(STORAGE, cardId))
            isOnPhone -> freeBytesIn(privateFolder.parentFile ?: privateFolder)
            // A cloud folder, or one on another computer: its size is not known.
            else -> null
        }
        val spareBytes = if (isOnPhone) SPARE_BYTES_ON_PHONE else SPARE_BYTES
        return answer(Room(expectedBytes + spareBytes, freeBytes), expectedBytes, cardId)
    }

    /** For files that are written straight into the phone's own storage, so it holds them once. */
    fun checkOnPhone(expectedBytes: Long): SongFileRoomCheck =
        answer(Room(expectedBytes + SPARE_BYTES, freeBytesIn(privateFolder.parentFile ?: privateFolder)), expectedBytes, cardId = null)

    private fun answer(room: Room, expectedBytes: Long, cardId: String?): SongFileRoomCheck {
        val problem = when {
            cardId != null && expectedBytes > MAX_FAT_FILE_BYTES && isFat(cardId) -> SongFileProblem.TOO_LARGE
            room.leftBytes < 0 -> SongFileProblem.NO_SPACE
            else -> null
        }
        return SongFileRoomCheck(room.neededBytes, room.freeBytes, problem)
    }

    /** A storage that does not say how much is free counts as large enough. */
    private class Room(val neededBytes: Long, val freeBytes: Long?) {
        val leftBytes: Long get() = freeBytes?.minus(neededBytes) ?: Long.MAX_VALUE
    }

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

        /**
         * Left free on the phone's own storage by [checkWrittenOnce], for a file of many GB: after it the small automatic
         * backups, the app's own notes and Android itself still need room.
         */
        const val SPARE_BYTES_ON_PHONE = 500L * 1024 * 1024

        private const val FAT = "vfat"
        private const val MOUNTS = "/proc/self/mounts"
        private const val STORAGE = "/storage"

        /** Shows the phone's Download folder, with ids that hold no path. */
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
