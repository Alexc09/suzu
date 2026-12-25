package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import com.kyant.taglib.AudioPropertiesReadStyle
import com.kyant.taglib.Metadata
import com.kyant.taglib.Picture
import com.kyant.taglib.TagLib
import java.io.File

/**
 * [TagWriter] on TagLib (io.github.kyant0:taglib). TagLib closes each descriptor it is given,
 * so it always gets a detached duplicate. It picks the file format from the descriptor's file
 * name, so work copies keep the song's own extension. Pictures go through TagLib's PICTURE
 * property, which covers MP3 (APIC), M4A (`covr`), FLAC and Ogg/Opus (PICTURE blocks), except
 * removing every cover from an MP4, which [Mp4CoverRemover] does. [Id3Comments] saves the texts of an MP3.
 * A file that could end the app inside TagLib counts as unreadable ([SafeForTagLib]).
 */
class TagLibTagWriter : TagWriter {
    override fun read(file: File): FileTagSnapshot? =
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            if (!SafeForTagLib.check(pfd)) return null
            val metadata: Metadata = TagLib.getMetadata(pfd.dup().detachFd(), true) ?: return null
            val audio = TagLib.getAudioProperties(pfd.dup().detachFd(), AudioPropertiesReadStyle.Fast)
                ?: return null
            FileTagSnapshot(
                properties = metadata.propertyMap.mapValues { it.value.toList() },
                audioLengthMs = audio.length,
                pictures = metadata.pictures.map(::coverOf),
            )
        }

    override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean =
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_WRITE).use { pfd ->
            if (!SafeForTagLib.check(pfd)) return false
            val isSaved = if (TagFileRules.isMp3(file.name)) {
                Id3Comments.save(properties, write = { saveTexts(pfd, it) }, readComments = { readComments(pfd) })
            } else {
                saveTexts(pfd, properties)
            }
            if (!isSaved) return false
            when {
                pictures == null -> true
                // TagLib would write an empty `covr` box, which stops Android playing the file.
                pictures.isEmpty() && TagFileRules.isMp4(file.name) -> Mp4CoverRemover.removeCovers(file)
                else -> TagLib.savePictures(pfd.dup().detachFd(), pictures.map(::pictureOf).toTypedArray())
            }
        }

    private fun saveTexts(pfd: ParcelFileDescriptor, properties: Map<String, List<String>>): Boolean =
        TagLib.savePropertyMap(pfd.dup().detachFd(), properties.mapValuesTo(HashMap()) { it.value.toTypedArray() })

    private fun readComments(pfd: ParcelFileDescriptor): List<String> =
        TagLib.getMetadata(pfd.dup().detachFd(), false)?.propertyMap?.get("COMMENT").orEmpty().toList()

    /** The editable tags and the number of pictures of a song read in place (no copy). */
    fun readEditable(pfd: ParcelFileDescriptor): EditableTags? {
        if (!SafeForTagLib.check(pfd)) return null
        val metadata: Metadata = TagLib.getMetadata(pfd.dup().detachFd(), true) ?: return null
        return EditableTags(
            TagFileRules.editableOnly(metadata.propertyMap.mapValues { it.value.toList() }),
            metadata.pictures.size,
        )
    }

    /**
     * Every picture of a song read in place (no copy), in file order; null when the file can't be
     * read. No pictures may also mean that TagLib can't read the file, so then the tags are tried.
     */
    fun readPictures(pfd: ParcelFileDescriptor): List<CoverPicture>? {
        if (!SafeForTagLib.check(pfd)) return null
        val pictures = TagLib.getPictures(pfd.dup().detachFd()).map(::coverOf)
        if (pictures.isEmpty() && TagLib.getMetadata(pfd.dup().detachFd(), false) == null) return null
        return pictures
    }

    private fun coverOf(picture: Picture) =
        CoverPicture(picture.data, picture.mimeType, picture.pictureType, picture.description)

    private fun pictureOf(cover: CoverPicture) =
        Picture(cover.data, cover.description, cover.pictureType, cover.mimeType)
}

/** A song's editable tags as read in place, and how many pictures it holds. */
data class EditableTags(val properties: Map<String, List<String>>, val pictureCount: Int)
