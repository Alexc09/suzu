package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.bridge.TrimProblem
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteResult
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
 * their choice, so the procedure must never lose the song): cut a copy into a work file, decode the
 * work file and check its length against what the cutter expects and against the asked range, then
 * [SafeSongWrite] writes it over the song.
 */
class SafeTrim(
    private val files: SongFileStore,
    private val cutterFor: (extension: String) -> SongCutter?,
    private val decodedLength: DecodedLength,
    private val songWrite: SafeSongWrite,
    private val workDir: File,
    private val freeBytes: () -> Long,
) {
    /**
     * What [trim] did: null [problem] when saved, with the length the cut file decodes to.
     * [rescuedPath] is where the old song is after RESTORE_FAILED; null when the app keeps it.
     */
    data class Outcome(val problem: TrimProblem?, val durationMs: Long = 0, val rescuedPath: String? = null)

    private class Cut(val durationMs: Long = 0, val problem: TrimProblem? = null)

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
        val work = File(workDir, "work-$mediaStoreId.$extension")
        var cut = Cut()
        try {
            val result = songWrite.write(song) { original ->
                cut = cutInto(work, original, cutter, range)
                work.takeIf { cut.problem == null }
            }
            return when (result) {
                SongWriteResult.Saved -> Outcome(null, cut.durationMs)
                SongWriteResult.NotMade -> Outcome(cut.problem)
                SongWriteResult.ReadFailed -> Outcome(TrimProblem.FILE_NOT_FOUND)
                SongWriteResult.AccessDenied -> Outcome(TrimProblem.ACCESS_DENIED)
                SongWriteResult.LeftAsItWas -> Outcome(TrimProblem.WRITE_FAILED)
                SongWriteResult.BrokenEarlier -> Outcome(TrimProblem.BROKEN_EARLIER)
                is SongWriteResult.Broken -> Outcome(TrimProblem.RESTORE_FAILED, rescuedPath = result.rescuedPath)
            }
        } finally {
            work.delete()
        }
    }

    private fun cutInto(work: File, original: File, cutter: SongCutter, range: TrimRange): Cut {
        val expected = try {
            cutter.cut(original, work, range)
        } catch (e: TrimTooShortException) {
            return Cut(problem = TrimProblem.BAD_RANGE)
        } catch (e: TrimCutException) {
            return Cut(problem = TrimProblem.CUT_FAILED)
        } catch (e: IOException) {
            return Cut(problem = TrimProblem.CUT_FAILED)
        } catch (e: OutOfMemoryError) {
            // A file with millions of tiny frames: its tables don't fit, and the song is untouched.
            return Cut(problem = TrimProblem.CUT_FAILED)
        }
        val decodedMs = decodedLength.durationMsOf(work)
        val isWhole = decodedMs != null &&
            abs(decodedMs - expected.durationMs) <= LENGTH_TOLERANCE_MS &&
            fillsRange(decodedMs, original, range, LENGTH_TOLERANCE_MS + expected.precisionMs)
        return if (isWhole) Cut(decodedMs) else Cut(problem = TrimProblem.VERIFY_FAILED)
    }

    /**
     * Whether [decodedMs] is as long as [range], so that a cutter that skips sound is caught: its
     * own expected length misses the same sound. Where the range may go past the song's end, the
     * decoded length of [original] tells where that is, as a file's own header can be wrong.
     */
    private fun fillsRange(decodedMs: Long, original: File, range: TrimRange, toleranceMs: Long): Boolean {
        if (range.endMs != null) {
            val askedMs = range.endMs - range.startMs
            if (decodedMs > askedMs + toleranceMs) return false
            if (decodedMs >= askedMs - toleranceMs) return true
        }
        val songMs = decodedLength.durationMsOf(original) ?: return false
        val endMs = minOf(range.endMs ?: songMs, songMs)
        // Longer is fine here: a header with too low a frame count makes the decoder stop early in
        // the old song, and the cut file has the right count.
        return decodedMs >= endMs - range.startMs - toleranceMs
    }

    companion object {
        /** How far a decoded length may be off: decoders drop or add some samples at the ends. */
        const val LENGTH_TOLERANCE_MS = 100L
    }
}
