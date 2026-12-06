package dev.musicplayer.music_player.trim

import java.nio.ByteBuffer

/** One MPEG audio frame header (ISO 11172-3 / 13818-3), decoded from its 4 bytes. */
data class Mp3FrameHeader(
    /** 1 = MPEG-1, 2 = MPEG-2, 25 = MPEG-2.5. */
    val version: Int,
    val layer: Int,
    val sampleRate: Int,
    val bitrateKbps: Int,
    val isMono: Boolean,
    val isCrcProtected: Boolean,
    val frameBytes: Int,
) {
    val samplesPerFrame: Int
        get() = when {
            layer == 1 -> 384
            layer == 3 && version != 1 -> 576
            else -> 1152
        }

    /** Where a Xing/Info tag starts in this frame: after the header and the side information. */
    val xingOffset: Int
        get() = 4 + when {
            version == 1 -> if (isMono) 17 else 32
            else -> if (isMono) 9 else 17
        }

    /** Same stream: frames of one song keep their version, layer and rate. */
    fun isSameStreamAs(other: Mp3FrameHeader): Boolean =
        version == other.version && layer == other.layer && sampleRate == other.sampleRate

    companion object {
        private val MPEG1_RATES = intArrayOf(44100, 48000, 32000)

        // Bitrates in kbps by index 1..14 (0 is "free format", 15 is invalid).
        private val V1_L1 = intArrayOf(32, 64, 96, 128, 160, 192, 224, 256, 288, 320, 352, 384, 416, 448)
        private val V1_L2 = intArrayOf(32, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384)
        private val V1_L3 = intArrayOf(32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320)
        private val V2_L1 = intArrayOf(32, 48, 56, 64, 80, 96, 112, 128, 144, 160, 176, 192, 224, 256)
        private val V2_L23 = intArrayOf(8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160)

        /** The header at [position] of [bytes], or null when these bytes are not a valid header. */
        fun parse(bytes: ByteBuffer, position: Int): Mp3FrameHeader? {
            if (position < 0 || position + 4 > bytes.limit()) return null
            val b0 = bytes.get(position).toInt() and 0xFF
            val b1 = bytes.get(position + 1).toInt() and 0xFF
            val b2 = bytes.get(position + 2).toInt() and 0xFF
            val b3 = bytes.get(position + 3).toInt() and 0xFF
            if (b0 != 0xFF || (b1 and 0xE0) != 0xE0) return null
            val version = when ((b1 shr 3) and 3) {
                0 -> 25
                2 -> 2
                3 -> 1
                else -> return null
            }
            val layer = when ((b1 shr 1) and 3) {
                1 -> 3
                2 -> 2
                3 -> 1
                else -> return null
            }
            val bitrateIndex = b2 shr 4
            // Free format (0) has no length in its header, so it can't be walked safely.
            if (bitrateIndex == 0 || bitrateIndex == 15) return null
            val rateIndex = (b2 shr 2) and 3
            if (rateIndex == 3) return null
            val sampleRate = MPEG1_RATES[rateIndex] / when (version) {
                1 -> 1
                2 -> 2
                else -> 4
            }
            val table = when {
                version == 1 && layer == 1 -> V1_L1
                version == 1 && layer == 2 -> V1_L2
                version == 1 -> V1_L3
                layer == 1 -> V2_L1
                else -> V2_L23
            }
            val bitrate = table[bitrateIndex - 1]
            val padding = (b2 shr 1) and 1
            val frameBytes = when {
                layer == 1 -> (12 * bitrate * 1000 / sampleRate + padding) * 4
                layer == 3 && version != 1 -> 72 * bitrate * 1000 / sampleRate + padding
                else -> 144 * bitrate * 1000 / sampleRate + padding
            }
            return Mp3FrameHeader(
                version = version,
                layer = layer,
                sampleRate = sampleRate,
                bitrateKbps = bitrate,
                isMono = (b3 shr 6) == 3,
                isCrcProtected = (b1 and 1) == 0,
                frameBytes = frameBytes,
            )
        }
    }
}
