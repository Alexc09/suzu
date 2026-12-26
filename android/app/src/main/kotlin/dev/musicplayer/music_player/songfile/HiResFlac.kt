package dev.musicplayer.music_player.songfile

import android.content.Context
import android.media.MediaCodecList
import android.media.MediaFormat
import dev.musicplayer.music_player.analysis.FloatDecoders
import dev.musicplayer.music_player.sound.FalseFloatDecoders
import dev.musicplayer.music_player.sound.FloatDecoderRule
import dev.musicplayer.music_player.trim.FlacBlock
import dev.musicplayer.music_player.trim.FlacMetadata
import dev.musicplayer.music_player.trim.FlacStreamInfo
import dev.musicplayer.music_player.trim.Mp3Layout
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/** What a save needs to know to keep more than 16 bits of a FLAC. */
internal object HiResFlac {
    /** The bits per sample that the file's STREAMINFO says; null when there is none at its place. */
    fun bitsOf(file: FileChannel): Int? {
        var at = 0L
        while (true) {
            val head = file.read(at, Mp3Layout.ID3_HEADER_BYTES)
            if (head.limit() < Mp3Layout.ID3_HEADER_BYTES || !String(head.array(), Charsets.ISO_8859_1).startsWith(ID3_MARK)) break
            at += Mp3Layout.id3TagBytes(head, 0)
        }
        val infoAt = FlacMetadata.MARK.length + FlacBlock.HEADER_BYTES
        val start = file.read(at, infoAt + FlacStreamInfo.BYTES).order(ByteOrder.BIG_ENDIAN)
        val isFlac = start.limit() == infoAt + FlacStreamInfo.BYTES &&
            String(start.array(), 0, FlacMetadata.MARK.length, Charsets.ISO_8859_1) == FlacMetadata.MARK &&
            start.get(FlacMetadata.MARK.length).toInt() and BLOCK_TYPE_MASK == FlacBlock.STREAMINFO
        if (!isFlac) return null
        return ((start.getLong(infoAt + FlacStreamInfo.RATE_OFFSET) ushr BITS_SHIFT) and BITS_MASK).toInt() + 1
    }

    /**
     * The decoders that [FloatDecoderRule] trusts, as far as this phone has them, and what the player learnt about them.
     * [flac]: the song's file when it is a FLAC, for a phone whose reader gives only 16 bits of it.
     */
    fun floatDecoders(context: Context, flac: FileChannel?): FloatDecoders {
        val falseFloatDecoders = FalseFloatDecoders.of(context)
        return FloatDecoders(
            nameFor = { mimeType ->
                if (mimeType != MediaFormat.MIMETYPE_AUDIO_FLAC) {
                    null
                } else {
                    val onThisPhone = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.filter { !it.isEncoder }.map { it.name }
                    FloatDecoderRule.FLOAT_DECODERS.firstOrNull { it in onThisPhone && !falseFloatDecoders.contains(it) }
                }
            },
            isFalseFloat = FloatDecoderRule::isFalseFloat,
            onFalseFloat = falseFloatDecoders::add,
            openPackets = flac?.let { { FlacFrames(it) } },
        )
    }

    private const val ID3_MARK = "ID3"
    private const val BLOCK_TYPE_MASK = 0x7F
    private const val BITS_SHIFT = 36
    private const val BITS_MASK = 0x1FL
}
