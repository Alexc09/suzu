package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import com.kyant.taglib.AudioPropertiesReadStyle
import com.kyant.taglib.Metadata
import com.kyant.taglib.TagLib
import java.io.File

/**
 * [TagWriter] on TagLib (io.github.kyant0:taglib). TagLib closes each descriptor it is given,
 * so it always gets a detached duplicate. It picks the file format from the descriptor's file
 * name, so work copies keep the song's own extension.
 */
class TagLibTagWriter : TagWriter {
    override fun read(file: File): FileTagSnapshot? =
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            val metadata: Metadata = TagLib.getMetadata(pfd.dup().detachFd(), true) ?: return null
            val audio = TagLib.getAudioProperties(pfd.dup().detachFd(), AudioPropertiesReadStyle.Fast)
                ?: return null
            FileTagSnapshot(
                properties = metadata.propertyMap.mapValues { it.value.toList() },
                audioLengthMs = audio.length,
                pictureCount = metadata.pictures.size,
            )
        }

    override fun write(file: File, properties: Map<String, List<String>>): Boolean =
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_WRITE).use { pfd ->
            val map = HashMap<String, Array<String>>()
            for ((key, values) in properties) map[key] = values.toTypedArray()
            TagLib.savePropertyMap(pfd.dup().detachFd(), map)
        }

    /** The editable tags of a song read in place (no copy), from a read-only descriptor. */
    fun readEditable(pfd: ParcelFileDescriptor): Map<String, List<String>>? {
        val metadata: Metadata = TagLib.getMetadata(pfd.dup().detachFd(), false) ?: return null
        return TagFileRules.editableOnly(metadata.propertyMap.mapValues { it.value.toList() })
    }
}
