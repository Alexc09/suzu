package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.os.Build
import kotlin.math.ceil

/**
 * What saving a song would give. The numbers are null when they can't be known: all of them for a song that can't be
 * read or saved, the length and the size for one that does not say how long it is.
 */
data class SongFilePlan(
    /** Has the new file's ending. */
    val kind: SongFileKind? = null,
    /** Null for a kind that loses nothing. */
    val kbps: Int? = null,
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
    private val codecs: PhoneCodecs = AndroidPhoneCodecs,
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
        val kind = SongFileKind.of(header, codecs, sdkInt) ?: return SongFilePlan(problem = SongFileProblem.NOT_SUPPORTED)
        // 8D needs two ears, so it makes two channels of one.
        val channels = if (sound.targets.eightD > 0) STEREO else header.channels
        val size = header.lengthUs?.takeIf { it > 0 }?.let { NewFile(kind, header, it, songBytes, sound, channels) }
        // A song that does not say its length: its own size is the best guess for the room.
        val room = roomFor(size?.mostBytes ?: songBytes, treeUri)
        val problem = if (size?.isTooLarge == true) SongFileProblem.TOO_LARGE else room.problem
        return SongFilePlan(kind, kind.kbpsFor(channels), size?.lengthMs, size?.bytes, room.neededBytes, room.freeBytes, problem)
    }

    private class NewFile(
        private val kind: SongFileKind,
        private val song: SongHeader,
        songUs: Long,
        private val songBytes: Long,
        sound: SongFileSound,
        channels: Int,
    ) {
        private val songSeconds = songUs / MICROS_PER_SECOND
        private val tailSeconds = SongFileTailLength.of(sound)?.let { it.ringSeconds + SongFileTailLength.FADE_SECONDS } ?: 0.0
        private val seconds = songSeconds / sound.playback.speed + tailSeconds
        private val frames = ceil(seconds * kind.sampleRateFor(song.sampleRateHz)).toLong()

        val lengthMs = (seconds * MILLIS_PER_SECOND).toLong()

        val bytes: Long = bytesFor(channels)

        /**
         * For the room. An HE-AAC song with parametric stereo says that it has one channel, and only its decoder shows
         * that it has two. So every M4A gets the room of a stereo one, twice what a mono song needs.
         */
        val mostBytes: Long = if (kind == SongFileKind.M4A) bytesFor(STEREO) else bytes

        private fun bytesFor(channels: Int): Long = when (kind) {
            SongFileKind.MP3, SongFileKind.M4A, SongFileKind.OPUS -> (seconds * checkNotNull(kind.kbpsFor(channels)) * BYTES_PER_SECOND_PER_KBPS).toLong()
            // As many bytes a second and channel as the song itself.
            SongFileKind.FLAC -> (songBytes * (seconds / songSeconds) * channels / song.channels).toLong()
            SongFileKind.WAV -> WavEncoder.bytesFor(frames, channels, kind.bitsFor(song))
        }

        val isTooLarge = when (kind) {
            SongFileKind.WAV -> !WavEncoder.fits(frames, channels, kind.bitsFor(song))
            SongFileKind.M4A -> !M4aFile.fits(frames)
            SongFileKind.MP3, SongFileKind.FLAC, SongFileKind.OPUS -> false
        }
    }

    private companion object {
        const val STEREO = 2
        const val MICROS_PER_SECOND = 1_000_000.0
        const val MILLIS_PER_SECOND = 1_000
        const val BYTES_PER_SECOND_PER_KBPS = 125
    }
}
