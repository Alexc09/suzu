package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.os.Build
import kotlin.math.ceil

/**
 * What saving a song would give. The numbers are null when they can't be known: all of them for a song that can't be
 * read or saved, the length and the size for one that does not say how long it is.
 */
data class SongFilePlan(
    /** Has the new file's ending and kbps. */
    val kind: SongFileKind? = null,
    /** With the longest time the echoes may take to ring out, so a few seconds too long at most. */
    val lengthMs: Long? = null,
    /** Without the cover. Exact for a WAV, but for the echoes; a guess for a FLAC. */
    val bytes: Long? = null,
    val neededBytes: Long? = null,
    val freeBytes: Long? = null,
    /** Null: the song can be saved. */
    val problem: SongFileProblem? = null,
)

/** Looks at a song before it is saved. Reads only the file's headers. Blocking, but short. */
class SongFilePlanner(
    private val songs: SongOpener,
    /** [SongFileRoom.check]. */
    private val roomFor: (expectedBytes: Long, treeUri: Uri?) -> SongFileRoomCheck,
    private val sdkInt: Int = Build.VERSION.SDK_INT,
) {
    /** For a file in the picked folder, or in Music/Suzu for null. */
    fun plan(song: Uri, treeUri: Uri?, sound: SongFileSound): SongFilePlan {
        val (header, songBytes) = try {
            songs.open(song).use { it.header() to it.stamp().bytes }
        } catch (e: Exception) {
            // Whatever it was, the song can't be read, and saving it would end the same way.
            return SongFilePlan(problem = SongFileProblem.SONG_UNREADABLE)
        }
        val kind = SongFileKind.of(header, sdkInt) ?: return SongFilePlan(problem = SongFileProblem.NOT_SUPPORTED)
        val size = header.lengthUs?.takeIf { it > 0 }?.let { NewFile(kind, header, it, songBytes, sound) }
        // A song that does not say its length: its own size is the best guess for the room.
        val room = roomFor(size?.bytes ?: songBytes, treeUri)
        val problem = if (size?.isTooLarge == true) SongFileProblem.TOO_LARGE else room.problem
        return SongFilePlan(kind, size?.lengthMs, size?.bytes, room.neededBytes, room.freeBytes, problem)
    }

    private class NewFile(kind: SongFileKind, song: SongHeader, songUs: Long, songBytes: Long, sound: SongFileSound) {
        private val songSeconds = songUs / MICROS_PER_SECOND
        private val tailSeconds = SongFileTailLength.of(sound)?.let { it.ringSeconds + SongFileTailLength.FADE_SECONDS } ?: 0.0
        private val seconds = songSeconds / sound.playback.speed + tailSeconds
        private val frames = ceil(seconds * kind.sampleRateFor(song.sampleRateHz)).toLong()

        /** 8D needs two ears, so it makes two channels of one. */
        private val channels = if (sound.targets.eightD > 0) STEREO else song.channels

        val lengthMs = (seconds * MILLIS_PER_SECOND).toLong()

        val bytes: Long = when (kind) {
            SongFileKind.MP3 -> (seconds * checkNotNull(kind.kbps) * BYTES_PER_SECOND_PER_KBPS).toLong()
            // As many bytes a second and channel as the song itself.
            SongFileKind.FLAC -> (songBytes * (seconds / songSeconds) * channels / song.channels).toLong()
            SongFileKind.WAV -> WavEncoder.bytesFor(frames, channels, SongFileKind.BITS)
        }

        val isTooLarge = kind == SongFileKind.WAV && !WavEncoder.fits(frames, channels, SongFileKind.BITS)
    }

    private companion object {
        const val STEREO = 2
        const val MICROS_PER_SECOND = 1_000_000.0
        const val MILLIS_PER_SECOND = 1_000
        const val BYTES_PER_SECOND_PER_KBPS = 125
    }
}
