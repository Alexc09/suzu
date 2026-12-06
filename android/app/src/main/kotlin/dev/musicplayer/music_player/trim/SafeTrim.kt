package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.bridge.TrimProblem
import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import java.io.File
import java.io.IOException
import kotlin.math.abs

/** Decodes a whole file and says how long it plays; null when it does not decode. */
fun interface DecodedLength {
    fun durationMsOf(file: File): Long?
}

/**
 * Cuts one song so the file is either fully cut or left as it was (the user keeps no copy, by
 * their choice, so the procedure must never lose the song): copy it into the cache, cut that copy
 * into a work file, decode the work file and check its length (within [LENGTH_TOLERANCE_MS] of
 * what the cutter expects), write it over the song (same MediaStore id), check the size; on any
 * failure after the song's bytes were touched, write the copy back. Temporary files are always
 * deleted, except a copy that could not be put back, which moves to [rescueDir].
 */
class SafeTrim(
    private val files: SongFileStore,
    private val cutterFor: (extension: String) -> SongCutter?,
    private val decodedLength: DecodedLength,
    private val workDir: File,
    private val rescueDir: File,
    private val freeBytes: () -> Long,
) {
    /** What [trim] did: null [problem] when saved, with the length the cut file decodes to. */
    data class Outcome(val problem: TrimProblem?, val durationMs: Long = 0)

    fun trim(mediaStoreId: Long, range: TrimRange): Outcome {
        val song = files.find(mediaStoreId) ?: return Outcome(TrimProblem.FILE_NOT_FOUND)
        val extension = TrimFileTypes.extensionOf(song.displayName)
        val cutter = cutterFor(extension) ?: return Outcome(TrimProblem.UNSUPPORTED_FILE_TYPE)
        if (range.startMs < 0 || (range.endMs != null && range.endMs - range.startMs < TrimRange.MIN_KEPT_MS)) {
            return Outcome(TrimProblem.BAD_RANGE)
        }
        if (!files.isStorageWritable(song)) return Outcome(TrimProblem.STORAGE_NOT_WRITABLE)
        if (freeBytes() < 2 * song.sizeBytes) return Outcome(TrimProblem.NOT_ENOUGH_SPACE)
        workDir.mkdirs()
        val original = File(workDir, "original-$mediaStoreId.$extension")
        val work = File(workDir, "work-$mediaStoreId.$extension")
        var isOriginalNeeded = false
        try {
            try {
                files.copyInto(song, original)
            } catch (e: IOException) {
                return Outcome(TrimProblem.FILE_NOT_FOUND)
            }
            val expectedMs = try {
                cutter.cut(original, work, range)
            } catch (e: TrimTooShortException) {
                return Outcome(TrimProblem.BAD_RANGE)
            } catch (e: TrimCutException) {
                return Outcome(TrimProblem.CUT_FAILED)
            } catch (e: IOException) {
                return Outcome(TrimProblem.CUT_FAILED)
            }
            val decodedMs = decodedLength.durationMsOf(work) ?: return Outcome(TrimProblem.VERIFY_FAILED)
            if (abs(decodedMs - expectedMs) > LENGTH_TOLERANCE_MS) return Outcome(TrimProblem.VERIFY_FAILED)
            val writtenSize = try {
                files.overwrite(song, work)
            } catch (e: SecurityException) {
                // Opening for writing failed, so the song's bytes were not touched.
                return Outcome(TrimProblem.ACCESS_DENIED)
            } catch (e: IOException) {
                -1L
            }
            if (writtenSize == work.length()) return Outcome(null, decodedMs)
            if (putBack(song, original)) return Outcome(TrimProblem.WRITE_FAILED)
            isOriginalNeeded = true
            return Outcome(TrimProblem.RESTORE_FAILED)
        } finally {
            work.delete()
            if (isOriginalNeeded) {
                rescueDir.mkdirs()
                original.renameTo(File(rescueDir, song.displayName))
            } else {
                original.delete()
            }
        }
    }

    private fun putBack(song: SongFileInfo, original: File): Boolean =
        try {
            files.overwrite(song, original) == original.length()
        } catch (e: IOException) {
            false
        } catch (e: SecurityException) {
            false
        }

    companion object {
        /** How far the cut file's decoded length may be from the expected one. */
        const val LENGTH_TOLERANCE_MS = 100L
    }
}
