package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.PictureFile
import dev.musicplayer.music_player.bridge.SongPictureFiles
import java.io.File
import java.io.IOException
import java.util.UUID

/**
 * A song's pictures as files in [folder] (in the app's cache), for Flutter: a song with many scans
 * holds more than one bridge answer can carry. Flutter deletes them after use.
 */
class PictureFiles(private val folder: File) {
    /** Each picture in a file of its own, all or (after an exception) none. */
    fun write(pictures: List<CoverPicture>): SongPictureFiles {
        if (pictures.isEmpty()) return SongPictureFiles(folder = null, pictures = emptyList())
        val songFolder = File(folder, UUID.randomUUID().toString())
        var isWhole = false
        try {
            if (!songFolder.mkdirs()) throw IOException("Can't make a folder for the pictures")
            val files = pictures.mapIndexed { index, picture ->
                val file = File(songFolder, "$index")
                file.writeBytes(picture.data)
                PictureFile(
                    path = file.path,
                    sizeBytes = picture.data.size.toLong(),
                    mimeType = picture.mimeType,
                    pictureType = picture.pictureType,
                    description = picture.description,
                )
            }
            isWhole = true
            return SongPictureFiles(songFolder.path, files)
        } finally {
            if (!isWhole) songFolder.deleteRecursively()
        }
    }

    /** For the app's start: files left when the app was closed while Flutter used them. */
    fun deleteLeftovers() {
        folder.deleteRecursively()
    }
}
