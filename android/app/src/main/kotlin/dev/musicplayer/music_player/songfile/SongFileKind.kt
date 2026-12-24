package dev.musicplayer.music_player.songfile

import android.os.Build
import java.nio.channels.FileChannel

/** What a song becomes when it is saved as a new file. */
enum class SongFileKind(
    /** Of the new file's name, without the dot. */
    val ending: String,
    /** Null for a kind that loses nothing: its size depends on the sound. */
    val kbps: Int?,
) {
    MP3("mp3", kbps = 320),
    FLAC("flac", kbps = null),
    WAV("wav", kbps = null),
    ;

    /**
     * The rate the new file gets. An MP3 has 320 kbps at 32, 44.1 and 48 kHz only, so a song below that goes up to the
     * one of 44.1 and 48 kHz that is a whole multiple of its own.
     */
    fun sampleRateFor(songRateHz: Int): Int = when {
        this != MP3 || songRateHz >= LOWEST_MP3_RATE_HZ -> songRateHz
        CD_RATE_HZ % songRateHz == 0 -> CD_RATE_HZ
        else -> VIDEO_RATE_HZ
    }

    /** The encoder that writes this kind into [file], a channel for reading and writing at any place. */
    fun openEncoder(file: FileChannel, sampleRateHz: Int, channels: Int): SongEncoder = when (this) {
        MP3 -> Mp3Encoder(file, sampleRateHz, channels)
        FLAC -> FlacEncoder(file, sampleRateHz, channels, BITS)
        WAV -> WavEncoder(file, sampleRateHz, channels, BITS)
    }

    companion object {
        /** The decoder gives 16 bits of a FLAC and a WAV, also of one with 24. */
        val BITS = SampleBits.SIXTEEN

        private const val LOWEST_MP3_RATE_HZ = 32_000
        private const val CD_RATE_HZ = 44_100
        private const val VIDEO_RATE_HZ = 48_000
        private const val MOST_CHANNELS = 2

        /** By what is in the song's file, not by its name. Null: this song can't be saved as a file (yet). */
        fun of(song: SongHeader, sdkInt: Int = Build.VERSION.SDK_INT): SongFileKind? {
            if (song.channels !in 1..MOST_CHANNELS) return null
            return when (song.type) {
                "mp3" -> MP3
                // Android's own FLAC encoder loses the last block before Android 9.
                "flac" -> FLAC.takeIf { sdkInt >= Build.VERSION_CODES.P }
                "wav" -> WAV
                // AAC and Opus ("m4a", "ogg") get their kinds here, once there are encoders for them.
                else -> null
            }
        }
    }
}
