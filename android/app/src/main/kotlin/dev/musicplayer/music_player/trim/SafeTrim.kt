package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.bridge.TrimProblem
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongFileType
import dev.musicplayer.music_player.songwrite.SongFileUsers
import dev.musicplayer.music_player.songwrite.SongWriteResult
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
 * their choice, so the procedure must never lose the song): cut a copy into a work file, decode the
 * work file and check its length against what the cutter expects and against the asked range, then
 * [SafeSongWrite] writes it over the song. A song that is not as long as the user was shown is left
 * alone: sound they never saw would be cut away.
 */
class SafeTrim(
    private val files: SongFileStore,
    private val cutterFor: (extension: String) -> SongCutter?,
    private val decodedLength: DecodedLength,
    private val songWrite: SafeSongWrite,
    private val workDir: File,
    private val users: SongFileUsers = SongFileUsers.None,
    private val freeBytes: () -> Long,
) {
    /**
     * What [trim] did: null [problem] when saved, with the length the cut file decodes to.
     * [rescuedPath] is where the old song is after RESTORE_FAILED; null when the app keeps it.
     * [reason] is what the cutter said when it failed, for the log.
     */
    data class Outcome(
        val problem: TrimProblem?,
        val durationMs: Long = 0,
        val rescuedPath: String? = null,
        val reason: String? = null,
    )

    private class Cut(val durationMs: Long = 0, val problem: TrimProblem? = null, val reason: String? = null)

    /**
     * [shownMs] is the length of the song as the user saw it when they chose [range]. [songMs] gives the song's decoded length when it is already known for the file as it is
     * now (from its waveform), so the check need not decode the song again; null: not known.
     */
    fun trim(mediaStoreId: Long, range: TrimRange, shownMs: Long, songMs: () -> Long? = { null }): Outcome {
        val song = files.find(mediaStoreId) ?: return Outcome(TrimProblem.FILE_NOT_FOUND)
        val named = TrimFileTypes.extensionOf(song.displayName)
        val extension = realExtension(song, named)
        val cutter = cutterFor(extension) ?: return Outcome(TrimProblem.UNSUPPORTED_FILE_TYPE)
        if (range.startMs < 0 || (range.endMs != null && range.endMs - range.startMs < TrimRange.MIN_KEPT_MS)) {
            return Outcome(TrimProblem.BAD_RANGE)
        }
        if (!files.isStorageWritable(song)) return Outcome(TrimProblem.STORAGE_NOT_WRITABLE)
        if (freeBytes() < 2 * song.sizeBytes) return Outcome(TrimProblem.NOT_ENOUGH_SPACE)
        workDir.mkdirs()
        val work = File(workDir, "work-$mediaStoreId.$extension")
        // The copy of the song is named like the song; a cutter that goes by the name (TagLib) gets
        // one named by what the file really holds.
        val renamed = File(workDir, "source-$mediaStoreId.$extension").takeIf { extension != named }
        var cut = Cut()
        try {
            val result = songWrite.write(song, users) { original ->
                val source = renamed?.let { original.copyTo(it, overwrite = true) } ?: original
                cut = cutInto(work, source, cutter, range, shownMs, songMs)
                work.takeIf { cut.problem == null }
            }
            return when (result) {
                SongWriteResult.Saved -> Outcome(null, cut.durationMs)
                SongWriteResult.NotMade -> Outcome(cut.problem, reason = cut.reason)
                SongWriteResult.ReadFailed -> Outcome(TrimProblem.FILE_NOT_FOUND)
                SongWriteResult.AccessDenied -> Outcome(TrimProblem.ACCESS_DENIED)
                SongWriteResult.LeftAsItWas -> Outcome(TrimProblem.WRITE_FAILED)
                SongWriteResult.BrokenEarlier -> Outcome(TrimProblem.BROKEN_EARLIER)
                is SongWriteResult.Broken -> Outcome(TrimProblem.RESTORE_FAILED, rescuedPath = result.rescuedPath)
            }
        } catch (e: IOException) {
            // Only copying the song under its real type's name throws here; the song is untouched.
            return Outcome(TrimProblem.CUT_FAILED)
        } finally {
            work.delete()
            renamed?.delete()
        }
    }

    private fun realExtension(song: SongFileInfo, named: String): String = try {
        files.open(song).use { SongFileType.extensionOf(named, it) }
    } catch (e: IOException) {
        named
    } catch (e: SecurityException) {
        named
    }

    private fun cutInto(
        work: File,
        original: File,
        cutter: SongCutter,
        range: TrimRange,
        shownMs: Long,
        knownSongMs: () -> Long?,
    ): Cut {
        val decodedSongMs by lazy { knownSongMs() ?: decodedLength.durationMsOf(original) }
        val expected = try {
            cutter.cut(original, work, range) { decodedSongMs }
        } catch (e: TrimTooShortException) {
            return Cut(problem = TrimProblem.BAD_RANGE)
        } catch (e: TrimCutException) {
            return Cut(problem = TrimProblem.CUT_FAILED, reason = e.message)
        } catch (e: IOException) {
            return Cut(problem = TrimProblem.CUT_FAILED, reason = e.message)
        } catch (e: OutOfMemoryError) {
            // A file with millions of tiny frames: its tables don't fit, and the song is untouched.
            return Cut(problem = TrimProblem.CUT_FAILED)
        }
        val songMs = decodedSongMs
        if (songMs == null || !wasAllShown(shownMs, songMs, expected.songMs, range)) {
            return Cut(problem = TrimProblem.VERIFY_FAILED)
        }
        val decodedMs = decodedLength.durationMsOf(work)
        val isWhole = decodedMs != null &&
            abs(decodedMs - expected.durationMs) <= LENGTH_TOLERANCE_MS &&
            fillsRange(decodedMs, range, LENGTH_TOLERANCE_MS + expected.precisionMs, songMs)
        return if (isWhole) Cut(decodedMs) else Cut(problem = TrimProblem.VERIFY_FAILED)
    }

    /**
     * Whether the song is as long as the user was shown: by its decoder ([songMs]), and by the
     * cutter's count of its frames ([countedMs]), as a wrong header can stop the decoder early.
     * Sound past the shown end that stays in the song does no harm.
     */
    private fun wasAllShown(shownMs: Long, songMs: Long, countedMs: Long?, range: TrimRange): Boolean {
        if (abs(songMs - shownMs) > SHOWN_TOLERANCE_MS) return false
        return range.endMs == null || countedMs == null || countedMs - shownMs <= SHOWN_TOLERANCE_MS
    }

    /**
     * Whether [decodedMs] is as long as [range], so that a cutter that skips sound is caught: its
     * own expected length misses the same sound. Where the range may go past the song's end, the
     * song's decoded length ([songMs]) tells where that is, as a file's own header can be wrong.
     */
    private fun fillsRange(decodedMs: Long, range: TrimRange, toleranceMs: Long, songMs: Long): Boolean {
        if (range.endMs != null) {
            val askedMs = range.endMs - range.startMs
            if (decodedMs > askedMs + toleranceMs) return false
            if (decodedMs >= askedMs - toleranceMs) return true
        }
        val endMs = minOf(range.endMs ?: songMs, songMs)
        // Longer is fine here: a header with too low a frame count makes the decoder stop early in
        // the old song, and the cut file has the right count.
        return decodedMs >= endMs - range.startMs - toleranceMs
    }

    companion object {
        /** How far a decoded length may be off: decoders drop or add some samples at the ends. */
        const val LENGTH_TOLERANCE_MS = 100L

        /**
         * How far the song's length may be from the one the user was shown. The trim page shows the
         * media store's length when it is within 250 ms of the decoded one; the rest is for what
         * decoders leave out at the ends.
         */
        const val SHOWN_TOLERANCE_MS = 500L
    }
}
