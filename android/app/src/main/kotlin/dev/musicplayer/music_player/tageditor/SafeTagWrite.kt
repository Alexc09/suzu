package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongFileUsers
import dev.musicplayer.music_player.songwrite.SongWriteResult
import dev.musicplayer.music_player.songwrite.SongFileType
import java.io.File
import java.io.IOException

/**
 * Changes one song's tags so the file is either fully saved or left as it was: edit a work copy,
 * read it back and check it (with TagLib and with Android's own media reader), then
 * [SafeSongWrite] writes it over the song.
 */
class SafeTagWrite(
    private val files: SongFileStore,
    private val writer: TagWriter,
    private val androidReader: AndroidAudioReader,
    private val songWrite: SafeSongWrite,
    private val workDir: File,
    private val users: SongFileUsers = SongFileUsers.None,
    private val freeBytes: () -> Long,
) {
    /** [problem] is null when saved; [rescuedPath] as in SafeTrim.Outcome. */
    data class Outcome(val problem: TagFileProblem?, val rescuedPath: String? = null)

    /**
     * [pictures], when not null, become the file's only pictures (empty removes the cover); they
     * are checked byte for byte.
     */
    fun write(mediaStoreId: Long, edits: Map<String, List<String>>, pictures: List<CoverPicture>? = null): Outcome {
        val song = files.find(mediaStoreId) ?: return Outcome(TagFileProblem.FILE_NOT_FOUND)
        if (!TagFileRules.isSupportedFileType(song.displayName)) return Outcome(TagFileProblem.UNSUPPORTED_FILE_TYPE)
        if (!files.isStorageWritable(song)) return Outcome(TagFileProblem.STORAGE_NOT_WRITABLE)
        if (!TagFileRules.hasRoomForCopies(freeBytes(), song.sizeBytes)) return Outcome(TagFileProblem.NOT_ENOUGH_SPACE)
        workDir.mkdirs()
        var work: File? = null
        var editProblem: TagFileProblem? = null
        try {
            val result = songWrite.write(song, users) { original ->
                // TagLib picks the format by name: the work copy is named by what the file really
                // holds (an M4A named `.mp3` is edited as an M4A).
                val extension = SongFileType.extensionOf(TagFileRules.extensionOf(song.displayName), original)
                val copy = File(workDir, "work-$mediaStoreId.$extension").also { work = it }
                editProblem = editInto(copy, original, edits, pictures)
                copy.takeIf { editProblem == null }
            }
            return when (result) {
                SongWriteResult.Saved -> Outcome(null)
                SongWriteResult.NotMade -> Outcome(editProblem)
                SongWriteResult.ReadFailed -> Outcome(TagFileProblem.READ_FAILED)
                SongWriteResult.AccessDenied -> Outcome(TagFileProblem.ACCESS_DENIED)
                SongWriteResult.LeftAsItWas -> Outcome(TagFileProblem.WRITE_FAILED)
                SongWriteResult.BrokenEarlier -> Outcome(TagFileProblem.BROKEN_EARLIER)
                is SongWriteResult.Broken -> Outcome(TagFileProblem.RESTORE_FAILED, result.rescuedPath)
            }
        } catch (e: IOException) {
            // The work copy went away under the edit (Android empties a full cache); the song is untouched.
            return Outcome(TagFileProblem.WRITE_FAILED)
        } finally {
            work?.delete()
        }
    }

    private fun editInto(
        work: File,
        original: File,
        edits: Map<String, List<String>>,
        pictures: List<CoverPicture>?,
    ): TagFileProblem? {
        try {
            original.copyTo(work, overwrite = true)
        } catch (e: IOException) {
            return TagFileProblem.READ_FAILED
        }
        val before = readBeforeWrite(work) ?: return TagFileProblem.READ_FAILED
        val androidLengthBeforeMs = androidReader.audioTrackLengthMs(original)
        if (!writer.write(work, TagFileRules.merged(before.properties, edits), pictures)) {
            return TagFileProblem.WRITE_FAILED
        }
        val after = writer.read(work) ?: return TagFileProblem.VERIFY_FAILED
        if (!TagFileRules.readsBackAsExpected(work.name, before, after, edits, pictures)) return TagFileProblem.VERIFY_FAILED
        val androidLengthAfterMs = androidReader.audioTrackLengthMs(work)
        return if (TagFileRules.stillPlaysOnAndroid(androidLengthBeforeMs, androidLengthAfterMs)) {
            null
        } else {
            TagFileProblem.VERIFY_FAILED
        }
    }

    /** A function of its own, so that nothing holds the old pictures while the new ones are written and read. */
    private fun readBeforeWrite(work: File): TagsBeforeWrite? = writer.read(work)?.let(::TagsBeforeWrite)
}
