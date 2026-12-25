package dev.musicplayer.music_player.songfile

import android.os.ParcelFileDescriptor
import com.kyant.taglib.TagLib
import dev.musicplayer.music_player.tageditor.AndroidAudioReader
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.PictureChecksum
import dev.musicplayer.music_player.tageditor.SafeForTagLib
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import dev.musicplayer.music_player.tageditor.TagWriter
import dev.musicplayer.music_player.tageditor.TagsBeforeWrite
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.nio.file.StandardCopyOption

/** The tags of the song that is saved, read in place. Null when they can't be read. */
interface SourceTags {
    fun texts(): Map<String, List<String>>?

    /** All pictures at once: TagLib has no way to read them one by one. */
    fun pictures(): List<CoverPicture>?
}

/** [SourceTags] on TagLib. [open] gives the song anew each time; null when it is gone. */
class TagLibSourceTags(private val open: () -> ParcelFileDescriptor?) : SourceTags {
    override fun texts(): Map<String, List<String>>? = reading { song ->
        // TagLib closes the descriptor it gets.
        val tags = if (SafeForTagLib.check(song)) TagLib.getMetadata(song.dup().detachFd(), false) else null
        tags?.propertyMap?.mapValues { it.value.toList() }
    }

    override fun pictures(): List<CoverPicture>? = reading(TagLibTagWriter()::readPictures)

    private fun <T> reading(read: (ParcelFileDescriptor) -> T?): T? =
        try {
            open()?.use(read)
        } catch (e: IOException) {
            // The song was deleted or its card taken out after it was decoded: saved without its tags.
            null
        } catch (e: SecurityException) {
            // The same, for a song the app may no longer read.
            null
        }
}

enum class SongFileTagPart {
    /** Then players show the file name, which is the title. */
    TITLE,
    TEXTS,
    PICTURES,
}

/** How the tagging went. Whatever it says, the song's file is whole. */
data class SongFileTagResult(
    /** False: Android can't read the file, or its length is wrong, already without any tag. */
    val isPlayable: Boolean,
    /** What the source has, or may have, and the new file lacks. */
    val missing: Set<SongFileTagPart> = emptySet(),
    /** Texts that were written and read back differently, such as "01/02" as "1/2". For the log. */
    val changedTexts: Set<String> = emptySet(),
    /** A WAV: it never gets tags, so nothing counts as missing. */
    val isTypeWithoutTags: Boolean = false,
)

/**
 * Gives a new song file the tags of its source. Works on a copy in [workFolder] with the ending of
 * the new file, because TagLib goes by the ending and the app's own copy has none, and because a
 * write that goes wrong must not harm the song. Only a checked copy takes its place, in one step, so
 * [workFolder] must be on the same storage. Blocking; one song at a time.
 */
class SongFileTags(
    private val writer: TagWriter,
    private val androidReader: AndroidAudioReader,
    private val workFolder: File,
    private val freeBytes: () -> Long = { workFolder.usableSpace },
) {
    /**
     * [song] is the new file as encoded, [fileName] its name with the ending, [lengthMs] the
     * length of the frames written. [stopIfCancelled] is called before each try and ends the work by
     * throwing; the song is then as it was.
     */
    fun copyTo(
        song: File,
        fileName: String,
        source: SourceTags,
        change: SoundChange,
        lengthMs: Long,
        stopIfCancelled: () -> Unit = {},
    ): SongFileTagResult {
        val isPlayable = isWhole(song, lengthMs)
        if (!TagFileRules.isSupportedFileType(fileName)) return SongFileTagResult(isPlayable, isTypeWithoutTags = true)
        if (!isPlayable) return SongFileTagResult(isPlayable = false, missing = SongFileTagPart.entries.toSet())
        return try {
            workFolder.deleteRecursively()
            Files.createDirectories(workFolder.toPath())
            Tagging(song, fileName, source, change, lengthMs, stopIfCancelled).run()
        } catch (e: IOException) {
            // The storage is full, or the like. The song itself was not touched.
            nothingWritten()
        } finally {
            workFolder.deleteRecursively()
        }
    }

    private fun nothingWritten() = SongFileTagResult(isPlayable = true, missing = SongFileTagPart.entries.toSet())

    private fun isWhole(file: File, lengthMs: Long) =
        TagFileRules.stillPlaysOnAndroid(lengthMs, androidReader.audioTrackLengthMs(file))

    private inner class Tagging(
        private val song: File,
        private val fileName: String,
        private val source: SourceTags,
        change: SoundChange,
        private val lengthMs: Long,
        private val stopIfCancelled: () -> Unit,
    ) {
        private val work = File(workFolder, "work.${TagFileRules.extensionOf(fileName)}")
        private val sourceTexts = source.texts()
        private val title = fileName.substringBeforeLast('.')
        private val allTexts = SongFileTagRules.textsFor(sourceTexts.orEmpty(), title, change)
        private val onlyTitle = allTexts.filterKeys { it == SongFileTagRules.TITLE }

        /** Everything first; then without what may have been in the way. */
        fun run(): SongFileTagResult {
            val withoutTitle = allTexts - SongFileTagRules.TITLE
            return tryWith(allTexts, withPictures = true)
                ?: tryWith(withoutTitle, withPictures = true)
                ?: tryWith(allTexts, withPictures = false)
                ?: tryWith(withoutTitle, withPictures = false)
                ?: tryWith(onlyTitle, withPictures = false)
                ?: nothingWritten()
        }

        /** Null when the file with these tags is not good; the song is then as it was. */
        private fun tryWith(texts: Map<String, List<String>>, withPictures: Boolean): SongFileTagResult? {
            stopIfCancelled()
            val written = write(texts, withPictures) ?: return null
            if (!isWhole(work, lengthMs)) return null
            // Android goes by the header, which says nothing about a lost or empty end.
            if (!SoundBetweenTags.isSame(song, work)) return null
            val found = writer.read(work) ?: return null
            val changed = texts.filterNot { (key, values) -> isKept(key, values, found) }.keys
            if (SongFileTagRules.TITLE in changed) return null
            Files.move(work.toPath(), song.toPath(), StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE)
            val missing = buildSet {
                if (SongFileTagRules.TITLE !in texts) add(SongFileTagPart.TITLE)
                val hasAllTexts = sourceTexts != null && texts.keys.containsAll(allTexts.keys - SongFileTagRules.TITLE)
                if (!hasAllTexts) add(SongFileTagPart.TEXTS)
                if (found.pictures.map(::PictureChecksum) != written.pictures) add(SongFileTagPart.PICTURES)
            }
            return SongFileTagResult(isPlayable = true, missing, changed)
        }

        /** The pictures' bytes are free again when this returns: reading back needs as much. */
        private fun write(texts: Map<String, List<String>>, withPictures: Boolean): Written? {
            val pictures = if (withPictures) readPictures() else null
            val pictureBytes = pictures.orEmpty().sumOf { it.data.size.toLong() }
            // TagLib does not say when the storage gets full halfway, so there must be enough.
            if (freeBytes() < song.length() + ROOM_PER_PICTURE_BYTE * pictureBytes + SPARE_BYTES) {
                if (pictureBytes > 0) return null
                throw IOException("No room to write the tags")
            }
            song.copyTo(work, overwrite = true)
            // An empty list would harm an M4A; the new file has no picture that must go.
            val isWritten = writer.write(work, texts, pictures?.ifEmpty { null })
            return if (isWritten) Written(pictures?.map(::PictureChecksum)) else null
        }

        private fun readPictures(): List<CoverPicture>? =
            try {
                source.pictures()?.let { SongFileTagRules.picturesFor(fileName, it) }
            } catch (e: OutOfMemoryError) {
                // Pictures can be larger than the memory an app gets. The song is worth more.
                null
            }

        /** As the tag editor counts it: without what a type of file writes in its own way. */
        private fun isKept(key: String, values: List<String>, found: FileTagSnapshot) = TagFileRules.readsBackAsExpected(
            work.name,
            TagsBeforeWrite(mapOf(key to values), found.audioLengthMs, emptyList()),
            found.copy(pictures = emptyList()),
            edits = emptyMap(),
        )
    }

    /** [pictures] is null when they could not be read or were left out: then they count as missing. */
    private class Written(val pictures: List<PictureChecksum>?)

    private companion object {
        /** An Ogg or Opus file holds a picture as text, a third larger. */
        const val ROOM_PER_PICTURE_BYTE = 2
        const val SPARE_BYTES = 16L * 1024 * 1024
    }
}
