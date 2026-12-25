package dev.musicplayer.music_player.songfile

import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.util.Log
import dev.musicplayer.music_player.analysis.OnlySixteenBitsException
import dev.musicplayer.music_player.sound.EffectsEngine
import dev.musicplayer.music_player.sound.NativeEffects
import dev.musicplayer.music_player.tageditor.MediaExtractorAudioReader
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.channels.FileChannel
import java.util.concurrent.CancellationException

/** One song to save. */
data class SongFileOrder(
    val song: Uri,
    /** With the ending of its [SongFileKind]. */
    val fileName: String,
    /** The picked folder; null for Music/Suzu. */
    val treeUri: Uri?,
    val sound: SongFileSound,
    /** The user wants the equalizer in the file, also when it changes nothing now. */
    val withEqualizer: Boolean,
)

/** A whole song file with its tags that only the app has so far. [madeOf]: the song as it was then. */
data class MadeSongFile(
    val note: UnfinishedSongFile,
    val madeOf: SongStamp,
    val lengthMs: Long,
    val missingTags: Set<SongFileTagPart>,
)

sealed interface SongFileOutcome {
    data class Saved(val file: SavedSongFile, val missingTags: Set<SongFileTagPart>) : SongFileOutcome

    /** Nothing is left of the save. */
    data object Cancelled : SongFileOutcome

    /**
     * [made] is there when only the last step failed: give it to [SongFileMaker.saveAgain], or to
     * [SongFileMaker.forget] when nobody will try again. Null: nothing is left of the save.
     */
    data class Failed(val problem: SongFileProblem, val made: MadeSongFile?, val cause: Exception) : SongFileOutcome
}

/**
 * Saves one song with its sound as a new file: its sound goes in pieces from the decoder through the
 * [SongFilePipeline] into the encoder, which writes the app's own copy; that gets the tags and is then copied into the
 * folder. A whole file or none is there afterwards. Blocking; one song at a time.
 *
 * `isCancelled` is asked often, until the file gets its name in the folder; after that the file counts as saved.
 * `onProgress` gets what [SongFileProgress] says. Both are called on the caller's thread.
 */
class SongFileMaker(
    private val songs: SongOpener,
    private val unfinished: UnfinishedSongFiles,
    private val tags: SongFileTags,
    private val publisher: SongFilePublisher,
    private val tagsOf: (File) -> SourceTags = Companion::tagsOfOwnCopy,
    private val newEffects: () -> EffectsEngine = ::NativeEffects,
    private val openEncoder: (SongFileKind, FileChannel, Int, Int, SampleBits) -> SongEncoder = SongFileKind::openEncoder,
    private val syncToDisk: (FileChannel) -> Unit = { it.force(true) },
    private val freeBytes: () -> Long = { unfinished.privateFolder.usableSpace },
    private val codecs: PhoneCodecs = AndroidPhoneCodecs,
    private val sdkInt: Int = Build.VERSION.SDK_INT,
) {
    fun save(order: SongFileOrder, isCancelled: () -> Boolean = { false }, onProgress: (Int?) -> Unit = {}): SongFileOutcome {
        val save = Save(isCancelled, SongFileProgress(onProgress))
        return save.outcomeOf { save.copyToFolder(save.make(order)) }
    }

    /**
     * Another try after [SongFileOutcome.Failed], maybe under another name (with the same ending) or in another folder.
     * The song itself is not needed any more; but if it was changed since, [order] is worked on from the start.
     */
    fun saveAgain(
        made: MadeSongFile,
        order: SongFileOrder,
        isCancelled: () -> Boolean = { false },
        onProgress: (Int?) -> Unit = {},
    ): SongFileOutcome {
        require(endingOf(order.fileName) == endingOf(made.note.fileName)) { "The file is a ${endingOf(made.note.fileName)}" }
        if (isChangedSince(made, order.song)) {
            forget(made)
            return save(order, isCancelled, onProgress)
        }
        val save = Save(isCancelled, SongFileProgress(onProgress))
        return save.outcomeOf { save.copyToFolder(save.rename(made, order.fileName, order.treeUri)) }
    }

    /** A song that is gone, or can't be read now, was not changed: the finished file is the best there is. */
    private fun isChangedSince(made: MadeSongFile, address: Uri): Boolean =
        try {
            val song = songs.open(address)
            try {
                song.stamp() != made.madeOf
            } finally {
                closeQuietly(song)
            }
        } catch (e: Exception) {
            Log.w(TAG, "The song can't be read any more; its finished file is used", e)
            false
        }

    /** Nobody will try [made] again. */
    fun forget(made: MadeSongFile) = unfinished.forget(made.note)

    private inner class Save(private val isCancelled: () -> Boolean, private val progress: SongFileProgress) {
        fun outcomeOf(work: () -> SongFileOutcome): SongFileOutcome =
            try {
                work()
            } catch (e: CancellationException) {
                SongFileOutcome.Cancelled
            } catch (e: Exception) {
                // Someone who cancelled does not want to read what went wrong at the same moment.
                if (isCancelled()) SongFileOutcome.Cancelled else SongFileOutcome.Failed(problemOf(e), made = null, e)
            }

        fun make(order: SongFileOrder): MadeSongFile {
            stopIfCancelled()
            val song = fromSong { songs.open(order.song) }
            try {
                return make(order, song)
            } finally {
                closeQuietly(song)
            }
        }

        private fun make(order: SongFileOrder, song: OpenSong): MadeSongFile {
            val stamp = fromSong(song::stamp)
            val header = fromSong(song::header)
            val kind = SongFileKind.of(header, codecs, sdkInt)
                ?: throw SongFileFailedException(SongFileProblem.NOT_SUPPORTED, "No new file can be made of this kind of song")
            // The name was made for the kind that the song had then.
            if (endingOf(order.fileName) != kind.ending) throw songChanged()
            val note = unfinished.begin(order.fileName, order.treeUri)
            return forgetOnFailure(note) {
                val lengthMs = writeSound(song, kind, kind.bitsFor(header), order.sound, unfinished.privateFile(note))
                progress.soundWritten()
                val missing = writeTags(note, fromSong(song::tags), changeOf(order.sound), lengthMs)
                // At the very end, as the tags were read from the song too.
                if (fromSong(song::stamp) != stamp) throw songChanged()
                MadeSongFile(note, stamp, lengthMs, missing)
            }
        }

        /**
         * Returns the new file's length in milliseconds. A phone whose decoder or encoder does not take [bits] writes 16,
         * from the song's start on.
         */
        private fun writeSound(song: OpenSong, kind: SongFileKind, bits: SampleBits, sound: SongFileSound, file: File): Long =
            try {
                writeSoundWith(bits, song, kind, sound, file)
            } catch (e: Exception) {
                if (bits == SampleBits.SIXTEEN || !isAboutBits(e)) throw e
                Log.w(TAG, "The song has more than 16 bits, but the new file gets 16", e)
                writeSoundWith(SampleBits.SIXTEEN, song, kind, sound, file)
            }

        private fun isAboutBits(error: Exception) =
            error is OnlySixteenBitsException || error is SongEncodeException && error.reason == SongEncodeException.Reason.FORMAT_NOT_TAKEN

        private fun writeSoundWith(bits: SampleBits, song: OpenSong, kind: SongFileKind, sound: SongFileSound, file: File): Long =
            RandomAccessFile(file, "rw").use { opened ->
                // An earlier try may have left something.
                opened.setLength(0)
                var sampleRateHz = 0
                val frames = SongEncoderSink { rateHz, channels ->
                    sampleRateHz = rateHz
                    openEncoder(kind, opened.channel, rateHz, channels, bits)
                }.use { sink ->
                    val source = ResampledSound(soundOf(song, bits), kind::sampleRateFor)
                    SongFilePipeline(sound, newEffects).run(source, sink, isCancelled)
                    stopIfCancelled()
                    sink.finish()
                }
                syncToDisk(opened.channel)
                frames * MILLIS_PER_SECOND / sampleRateHz
            }

        private fun soundOf(song: OpenSong, bits: SampleBits) = SongSoundSource { onPiece ->
            fromSong {
                var declared: DeclaredLength? = null
                var frames = 0L
                var sampleRateHz = 0
                val onLength = { length: DeclaredLength? ->
                    declared = length
                    progress.startSong(length?.frames)
                }
                song.decode(bits, isCancelled, onLength) { piece ->
                    onPiece(piece)
                    progress.addSongFrames(piece.frames)
                    frames += piece.frames
                    sampleRateHz = piece.sampleRateHz
                }
                failWhenCutOff(declared, frames, sampleRateHz)
            }
        }

        /** Android's reader ends a song it can't read any further as if that were the song's end. */
        private fun failWhenCutOff(declared: DeclaredLength?, frames: Long, sampleRateHz: Int) {
            if (declared == null || !declared.isExact) return
            val missingFrames = declared.frames - frames
            if (missingFrames * MILLIS_PER_SECOND > MOST_MISSING_MS * sampleRateHz) {
                throw IOException("The decoder gave $frames of ${declared.frames} frames")
            }
        }

        /** Another name is another title. The other tags are in the app's own copy already. */
        fun rename(made: MadeSongFile, fileName: String, treeUri: Uri?): MadeSongFile {
            val note = made.note.copy(fileName = fileName, treeUri = treeUri)
            return forgetOnFailure(note) {
                stopIfCancelled()
                val missing = if (fileName == made.note.fileName) made.missingTags else writeNewTitle(note, made)
                made.copy(note = note, missingTags = missing)
            }
        }

        /** Returns the tags that the file lacks after that. */
        private fun writeNewTitle(note: UnfinishedSongFile, made: MadeSongFile): Set<SongFileTagPart> {
            // A WAV has no tags, so none are missing.
            if (!TagFileRules.isSupportedFileType(note.fileName)) return made.missingTags
            val ownTags = tagsOf(unfinished.privateFile(note))
            val withOldTitle = made.missingTags + SongFileTagPart.TITLE
            // Writing over tags that can't be read would lose them; the old title is the smaller harm.
            if (ownTags.texts() == null) return withOldTitle
            val missing = writeTags(note, ownTags, UNCHANGED, made.lengthMs)
            // Without any tag written, the file is as it was, with the tags of the first time.
            if (missing.containsAll(SongFileTagPart.entries)) return withOldTitle
            return made.missingTags - SongFileTagPart.TITLE + missing
        }

        private fun writeTags(note: UnfinishedSongFile, source: SourceTags, change: SoundChange, lengthMs: Long): Set<SongFileTagPart> {
            stopIfCancelled()
            val result = tags.copyTo(unfinished.privateFile(note), note.fileName, source, change, lengthMs, ::stopIfCancelled)
            stopIfCancelled()
            if (!result.isPlayable) throw SongFileFailedException(SongFileProblem.WRITE_FAILED, "Android can't play the new file")
            return result.missing
        }

        fun copyToFolder(made: MadeSongFile): SongFileOutcome = forgetOnFailure(made.note) {
            progress.tagsWritten()
            val bytes = unfinished.privateFile(made.note).length()
            try {
                val file = publisher.save(made.note, beforePublish = ::stopIfCancelled) { copiedBytes ->
                    stopIfCancelled()
                    progress.copied(copiedBytes, bytes)
                }
                progress.saved()
                SongFileOutcome.Saved(file, made.missingTags)
            } catch (e: SongFileFailedException) {
                stopIfCancelled()
                SongFileOutcome.Failed(e.problem, made, e)
            }
        }

        private fun stopIfCancelled() {
            if (isCancelled()) throw CancellationException("Saving the song was cancelled")
        }
    }

    private inline fun <T> forgetOnFailure(note: UnfinishedSongFile, work: () -> T): T {
        var isDone = false
        try {
            return work().also { isDone = true }
        } finally {
            if (!isDone) unfinished.forget(note)
        }
    }

    /** Whatever goes wrong while the song is read, it can't be read; but for one that can be read with fewer bits. */
    private inline fun <T> fromSong(read: () -> T): T =
        try {
            read()
        } catch (e: OnlySixteenBitsException) {
            throw e
        } catch (e: Exception) {
            throw SongFileFailedException(SongFileProblem.SONG_UNREADABLE, "The song can't be read", e)
        }

    /** The song was only read, so an error now loses nothing. */
    private fun closeQuietly(song: OpenSong) {
        try {
            song.close()
        } catch (e: IOException) {
            Log.w(TAG, "The song was not closed", e)
        }
    }

    private fun songChanged() = SongFileFailedException(SongFileProblem.SONG_UNREADABLE, "The song was changed meanwhile")

    private fun problemOf(error: Exception): SongFileProblem = when (error) {
        is SongFileFailedException -> error.problem
        is SongSoundException -> when (error.reason) {
            SongSoundException.Reason.TOO_MANY_CHANNELS, SongSoundException.Reason.FORMAT_CHANGED -> SongFileProblem.NOT_SUPPORTED
            SongSoundException.Reason.NO_SOUND -> SongFileProblem.SONG_UNREADABLE
        }
        is SongEncodeException -> when (error.reason) {
            SongEncodeException.Reason.TOO_BIG -> SongFileProblem.TOO_LARGE
            SongEncodeException.Reason.NO_ENCODER, SongEncodeException.Reason.FORMAT_NOT_TAKEN -> SongFileProblem.NOT_SUPPORTED
            SongEncodeException.Reason.ENCODER_FAILED -> SongFileProblem.WRITE_FAILED
        }
        is IOException -> problemOfStorage(error)
        else -> SongFileProblem.WRITE_FAILED
    }

    /** The error of a file channel may not say that the storage is full, so the storage is asked too. */
    private fun problemOfStorage(error: IOException): SongFileProblem {
        val problem = SongFileProblem.of(error)
        val isFull = problem == SongFileProblem.WRITE_FAILED && freeBytes() < FULL_BELOW_BYTES
        return if (isFull) SongFileProblem.NO_SPACE else problem
    }

    companion object {
        /** The maker for this phone. */
        fun create(context: Context): SongFileMaker {
            val unfinished = UnfinishedSongFiles(context)
            return SongFileMaker(
                songs = AndroidSongs(context),
                unfinished = unfinished,
                tags = SongFileTags(TagLibTagWriter(), MediaExtractorAudioReader(), unfinished.tagFolder),
                publisher = SongFilePublisher(
                    context.contentResolver,
                    unfinished,
                    SongFileTargets(context.contentResolver, context.packageName)::of,
                ),
            )
        }

        private const val TAG = "SongFile"
        private const val MILLIS_PER_SECOND = 1_000

        /** Encoders round a song's length and count silence at its ends in different ways. */
        private const val MOST_MISSING_MS = 500L

        /** Less than one more piece of a WAV would need. */
        private const val FULL_BELOW_BYTES = 1024L * 1024
        private val UNCHANGED = SoundChange(speed = 1.0, isPitchChanged = false)

        private fun endingOf(fileName: String) = fileName.substringAfterLast('.')

        private fun changeOf(sound: SongFileSound) =
            SoundChange(sound.playback.speed.toDouble(), isPitchChanged = sound.playback.pitch != 1f)

        private fun tagsOfOwnCopy(file: File): SourceTags =
            TagLibSourceTags { ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY) }
    }
}
