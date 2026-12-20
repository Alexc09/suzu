package dev.musicplayer.music_player.trim

import androidx.annotation.OptIn
import androidx.media3.common.util.ParsableByteArray
import androidx.media3.common.util.UnstableApi
import androidx.media3.container.VorbisUtil
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** What cutting needs to know about the codec inside an Ogg file. */
internal sealed class OggCodec {
    /** Samples per second in page times. */
    abstract val sampleRate: Int

    /** How many decoded samples at the start are not played. */
    abstract val preSkip: Int

    /** How far the first page's time may be before the samples in it (they are then not played). */
    abstract val longestNegativeStart: Int

    /** How many samples before the chosen time a cut may start. */
    abstract val startPrecision: Int

    /**
     * How many samples a decoder gives for a packet, from its first two bytes and those of the
     * packet before it (null for the first). Throws [TrimCutException] for a packet it can't read.
     */
    abstract fun samplesOf(packetStart: PacketStart, before: PacketStart?): Int

    /** The first two bytes of a packet ([second] is 0 when there is only one). */
    class PacketStart(val first: Int, val second: Int)

    companion object {
        /** The codec that the first packet names, and how many header packets it has. */
        fun headerPacketCount(idPacket: ByteArray): Int = when {
            startsWith(idPacket, OpusCodec.ID_MARK) -> OpusCodec.HEADER_PACKETS
            startsWith(idPacket, VorbisCodec.ID_MARK) -> VorbisCodec.HEADER_PACKETS
            else -> throw TrimCutException("Neither Vorbis nor Opus")
        }

        fun from(headerPackets: List<ByteArray>): OggCodec =
            if (startsWith(headerPackets[0], OpusCodec.ID_MARK)) {
                OpusCodec(headerPackets[0])
            } else {
                VorbisCodec.from(headerPackets)
            }

        private fun startsWith(packet: ByteArray, mark: String): Boolean =
            packet.size >= mark.length && mark.indices.all { packet[it].toInt() == mark[it].code }
    }
}

/** Opus in Ogg (RFC 7845). Page times always count 48,000 samples a second. */
internal class OpusCodec(idPacket: ByteArray) : OggCodec() {
    override val sampleRate = 48_000
    override val preSkip: Int
    override val longestNegativeStart = 0
    override val startPrecision = 0

    init {
        // A higher major version (the upper four bits) may have another layout.
        if (idPacket.size < SHORTEST_ID_PACKET || idPacket[VERSION_OFFSET].toInt() and 0xF0 != 0) {
            throw TrimCutException("An unknown Opus header")
        }
        preSkip = ByteBuffer.wrap(idPacket).order(
            ByteOrder.LITTLE_ENDIAN,
        ).getShort(PRE_SKIP_OFFSET).toInt() and 0xFFFF
    }

    override fun samplesOf(packetStart: PacketStart, before: PacketStart?): Int {
        val frameCount = when (packetStart.first and 3) {
            0 -> 1
            1, 2 -> 2
            else -> packetStart.second and 0x3F
        }
        val samples = frameCount * samplesPerFrame(packetStart.first shr 3)
        if (samples !in 1..LONGEST_PACKET) throw TrimCutException("A bad Opus packet")
        return samples
    }

    /** RFC 6716, table 2: SILK 10 to 60 ms, hybrid 10 or 20 ms, CELT 2.5 to 20 ms. */
    private fun samplesPerFrame(config: Int): Int = when {
        config < 12 -> SILK_FRAMES[config % 4]
        config < 16 -> SILK_FRAMES[config % 2]
        else -> SHORTEST_FRAME shl (config % 4)
    }

    companion object {
        const val ID_MARK = "OpusHead"
        const val HEADER_PACKETS = 2
        const val PRE_SKIP_OFFSET = 10

        /**
         * The 80 ms that RFC 7845 (section 4.6) asks for, so that the decoder can settle after a
         * cut. Not more: players such as Media3 count this hidden sound in the time they show,
         * so lyrics and chords come early by as much. With 80 ms a held tone starts up to 9% off
         * and is right to 2% after 50 ms.
         */
        const val PRE_ROLL = 3_840
        private const val VERSION_OFFSET = 8
        private const val SHORTEST_ID_PACKET = 19
        private const val LONGEST_PACKET = 5760
        private const val SHORTEST_FRAME = 120
        private val SILK_FRAMES = intArrayOf(480, 960, 1920, 2880)
    }
}

/** Vorbis in Ogg (Vorbis I specification, section 4 and appendix A). */
internal class VorbisCodec private constructor(
    override val sampleRate: Int,
    private val shortBlock: Int,
    private val longBlock: Int,
    private val isModeLong: List<Boolean>,
) : OggCodec() {
    override val preSkip = 0
    override val longestNegativeStart = longBlock
    override val startPrecision = longBlock / 2

    /** Two blocks overlap: the first gives no sound, each next one a quarter of both sizes. */
    override fun samplesOf(packetStart: PacketStart, before: PacketStart?): Int {
        val size = blockSize(packetStart)
        return if (before == null) 0 else (blockSize(before) + size) / 4
    }

    private fun blockSize(packetStart: PacketStart): Int {
        val isAudio = packetStart.first and 1 == 0
        val modeBits = Int.SIZE_BITS - Integer.numberOfLeadingZeros(isModeLong.size - 1)
        val mode = (packetStart.first shr 1) and ((1 shl modeBits) - 1)
        if (!isAudio || mode >= isModeLong.size) throw TrimCutException("A bad Vorbis packet")
        return if (isModeLong[mode]) longBlock else shortBlock
    }

    companion object {
        const val ID_MARK = "\u0001vorbis"
        const val HEADER_PACKETS = 3

        @OptIn(UnstableApi::class)
        fun from(headerPackets: List<ByteArray>): VorbisCodec = try {
            val id = VorbisUtil.readVorbisIdentificationHeader(ParsableByteArray(headerPackets[0]))
            val modes = VorbisUtil.readVorbisModes(ParsableByteArray(headerPackets[2]), id.channels)
            if (id.sampleRate <= 0 || modes.isEmpty()) throw TrimCutException("Bad Vorbis headers")
            VorbisCodec(id.sampleRate, id.blockSize0, id.blockSize1, modes.map { it.blockFlag })
        } catch (e: java.io.IOException) {
            throw TrimCutException("Can't read the Vorbis headers: ${e.message}")
        } catch (e: RuntimeException) {
            // Media3's reader runs over the end of a damaged header.
            throw TrimCutException("Can't read the Vorbis headers: ${e.message}")
        }
    }
}
