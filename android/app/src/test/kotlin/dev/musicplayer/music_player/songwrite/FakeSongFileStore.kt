package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import java.io.File
import java.io.IOException

/** The process ended inside a write: nothing after it runs. */
class AppKilled : Error()

/** One song, whose file is a byte array. */
class FakeSongFileStore(var bytes: ByteArray, var mediaStoreId: Long = 42) : SongFileStore {
    var displayName = "song.mp3"
    var isWritable = true
    var isPresent = true
    var denyWrite = false
    var failNextOverwriteHalfway = false
    var failAllOverwritesAfterFirst = false
    var overwriteCount = 0

    /** Runs when the song is half written, and the app ends there. */
    var onKilledHalfway: (() -> Unit)? = null

    private val song
        get() = SongFileInfo(mediaStoreId, displayName, "/music/$displayName", bytes.size.toLong()).takeIf { isPresent }

    override fun find(mediaStoreId: Long) = song?.takeIf { it.mediaStoreId == mediaStoreId }

    override fun findByPath(dataPath: String) = song?.takeIf { it.dataPath == dataPath }

    override fun isStorageWritable(song: SongFileInfo) = isWritable

    override fun open(song: SongFileInfo) = if (isPresent) bytes.inputStream() else throw IOException("no file")

    override fun checkWritable(song: SongFileInfo) {
        if (denyWrite) throw SecurityException("no grant")
    }

    override fun overwrite(song: SongFileInfo, source: File) {
        if (denyWrite) throw SecurityException("no grant")
        overwriteCount++
        if (failAllOverwritesAfterFirst && overwriteCount > 1) throw IOException("storage gone")
        val incoming = source.readBytes()
        val half = incoming.copyOf(incoming.size / 2) // as a failed "rwt" write leaves it
        onKilledHalfway?.let { atDeath ->
            onKilledHalfway = null
            bytes = half
            atDeath()
            throw AppKilled()
        }
        if (failNextOverwriteHalfway) {
            failNextOverwriteHalfway = false
            bytes = half
            throw IOException("write failed")
        }
        bytes = incoming
    }
}

/** `Music/Rescued songs/`: adds a number to a taken name, as the media store does. */
class FakeRescuedSongs : RescuedSongs {
    val songs = linkedMapOf<String, ByteArray>()
    var isFull = false

    override fun save(original: File, displayName: String, sum: FileSum): String? {
        if (isFull) return null
        val name = generateSequence(0) { it + 1 }
            .map { if (it == 0) displayName else displayName.replaceFirst(".", " ($it).") }
            .first { it !in songs }
        songs[name] = original.readBytes()
        return "Music/Rescued songs/$name"
    }
}
