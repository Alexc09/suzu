package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import android.os.Build
import dev.musicplayer.music_player.songwrite.SongFormat
import java.nio.channels.FileChannel

/** What a song becomes when it is saved as a new file. */
enum class SongFileKind(
    /** Of the new file's name, without the dot. */
    val ending: String,
) {
    MP3("mp3"),
    FLAC("flac"),
    WAV("wav"),
    M4A("m4a"),
    OPUS("opus"),
    ;

    /** Null for a kind that loses nothing: its size depends on the sound. */
    fun kbpsFor(channels: Int): Int? = when (this) {
        MP3 -> MP3_KBPS
        M4A -> if (channels == 1) M4A_MONO_KBPS else M4A_STEREO_KBPS
        OPUS -> if (channels == 1) OPUS_MONO_KBPS else OPUS_STEREO_KBPS
        FLAC, WAV -> null
    }

    /**
     * The rate the new file gets. An MP3 has 320 kbps at 32, 44.1 and 48 kHz only, and AAC has no room for its kbps at
     * lower rates. So a song with another rate gets 44.1 kHz if that is a whole multiple of its own, else 48 kHz.
     * Opus knows only 48 kHz.
     */
    fun sampleRateFor(songRateHz: Int): Int = when {
        this == OPUS -> OpusEncoder.RATE_HZ
        this == FLAC || this == WAV || songRateHz in LOSSY_RATES_HZ -> songRateHz
        CD_RATE_HZ % songRateHz == 0 -> CD_RATE_HZ
        else -> VIDEO_RATE_HZ
    }

    /** What the new file of [song] gets, if the phone can. A kind that loses something has no such bits. */
    fun bitsFor(song: SongHeader): SampleBits = when (this) {
        FLAC, WAV -> SampleBits.forSong(song.realBits)
        MP3, M4A, OPUS -> SampleBits.SIXTEEN
    }

    /**
     * The encoder that writes this kind into [file], a channel for reading and writing at any place. [bits] count only
     * for a kind that loses nothing.
     */
    fun openEncoder(file: FileChannel, sampleRateHz: Int, channels: Int, bits: SampleBits = SampleBits.SIXTEEN): SongEncoder = when (this) {
        MP3 -> Mp3Encoder(file, sampleRateHz, channels)
        FLAC -> FlacEncoder(file, sampleRateHz, channels, bits)
        WAV -> WavEncoder(file, sampleRateHz, channels, bits)
        M4A -> AacEncoder.open(file, sampleRateHz, channels, bitsPerSecondFor(channels))
        OPUS -> OpusEncoder.open(file, channels, bitsPerSecondFor(channels))
    }

    private fun bitsPerSecondFor(channels: Int) = checkNotNull(kbpsFor(channels)) { "A $name has no fixed kbps" } * BITS_PER_KILOBIT

    companion object {
        private const val MP3_KBPS = 320
        private const val M4A_STEREO_KBPS = 256
        private const val M4A_MONO_KBPS = 128
        private const val OPUS_STEREO_KBPS = 192
        private const val OPUS_MONO_KBPS = 96
        private const val BITS_PER_KILOBIT = 1_000
        private const val CD_RATE_HZ = 44_100
        private const val VIDEO_RATE_HZ = 48_000
        private val LOSSY_RATES_HZ = setOf(32_000, CD_RATE_HZ, VIDEO_RATE_HZ)
        private const val MOST_CHANNELS = 2

        /** Android's own name for it is newer than the first Android that Suzu runs on. */
        private const val ALAC_MIME_TYPE = "audio/alac"

        /** By what is in the song's file, not by its name. Null: this song can't be saved as a file (yet). */
        fun of(song: SongHeader, codecs: PhoneCodecs, sdkInt: Int = Build.VERSION.SDK_INT): SongFileKind? {
            if (song.channels !in 1..MOST_CHANNELS) return null
            // Android's own FLAC encoder loses the last block before Android 9.
            val flac = FLAC.takeIf { sdkInt >= Build.VERSION_CODES.P }
            return when (SongFormat.ofExtension(song.type)) {
                SongFormat.MP3 -> MP3
                SongFormat.FLAC -> flac
                SongFormat.WAV -> WAV
                SongFormat.M4A -> when (song.trackMimeType) {
                    MediaFormat.MIMETYPE_AUDIO_AAC -> M4A.takeIf { canEncodeAac(song, codecs) }
                    ALAC_MIME_TYPE -> flac?.takeIf { codecs.canDecode(ALAC_MIME_TYPE) }
                    else -> null
                }
                // Android has no Vorbis encoder, so an Ogg Vorbis song becomes an Opus file too.
                SongFormat.OGG -> when (song.trackMimeType) {
                    MediaFormat.MIMETYPE_AUDIO_OPUS, MediaFormat.MIMETYPE_AUDIO_VORBIS ->
                        OPUS.takeIf { sdkInt >= Build.VERSION_CODES.Q && canEncodeOpus(song, codecs) }
                    else -> null
                }
                null -> null
            }
        }

        /** Also two channels for a song of one, as 8D makes two of it. */
        private fun channelsOfNewFile(song: SongHeader) = song.channels..MOST_CHANNELS

        private fun canEncodeAac(song: SongHeader, codecs: PhoneCodecs): Boolean =
            channelsOfNewFile(song).all { channels ->
                codecs.canEncodeAac(M4A.sampleRateFor(song.sampleRateHz), channels, M4A.bitsPerSecondFor(channels))
            }

        private fun canEncodeOpus(song: SongHeader, codecs: PhoneCodecs): Boolean =
            channelsOfNewFile(song).all { channels -> codecs.canEncodeOpus(channels, OPUS.bitsPerSecondFor(channels)) }
    }
}
