package dev.musicplayer.music_player.analysis.job

import java.io.File
import java.io.IOException

/**
 * Analysed songs waiting for Flutter to save them, one file per song (`<mediaStoreId>.bin`).
 * Flutter may not be running while the job works, so results wait here until it takes them.
 */
class AnalysisInbox(private val folder: File) {

    /** Throws an [IOException] when it can't be written (the storage is full). */
    fun write(mediaStoreId: Long, encoded: ByteArray) {
        folder.mkdirs()
        val partial = File(folder, "$mediaStoreId$PARTIAL_SUFFIX")
        partial.writeBytes(encoded)
        // Rename last, so a killed process never leaves half a result behind.
        if (!partial.renameTo(fileOf(mediaStoreId))) throw IOException("Could not save the result of song $mediaStoreId")
    }

    fun ids(): Set<Long> = files().mapNotNull { it.name.removeSuffix(SUFFIX).toLongOrNull() }.toSet()

    /** Up to [maxCount] results, oldest first; with [only], of these songs. The others are not read. */
    fun read(maxCount: Int, only: Set<Long>? = null): List<Pair<Long, ByteArray>> =
        files().filter { only == null || it.name.removeSuffix(SUFFIX).toLongOrNull() in only }
            .sortedWith(compareBy({ it.lastModified() }, { it.name })).take(maxCount).mapNotNull { file ->
            file.name.removeSuffix(SUFFIX).toLongOrNull()?.let { it to file.readBytes() }
        }

    fun delete(mediaStoreIds: List<Long>) {
        mediaStoreIds.forEach { fileOf(it).delete() }
    }

    private fun files(): List<File> = folder.listFiles { file -> file.name.endsWith(SUFFIX) }?.toList().orEmpty()

    private fun fileOf(mediaStoreId: Long) = File(folder, "$mediaStoreId$SUFFIX")

    private companion object {
        const val SUFFIX = ".bin"
        const val PARTIAL_SUFFIX = ".part"
    }
}
