package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import dev.musicplayer.music_player.trim.OggCodec
import dev.musicplayer.music_player.trim.OggPageWriter
import dev.musicplayer.music_player.trim.OpusCodec
import dev.musicplayer.music_player.trim.TrimCutException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.Channels
import java.nio.channels.FileChannel
import kotlin.random.Random

/**
 * Writes Opus packets into [file] at its position, as an Ogg file (RFC 7845). The header tells players how much silence
 * to leave out in front, and the last page's time is where the song ends, which cuts the rest of its last packet.
 *
 * Only the page being filled is in memory, and one packet: which one is the last is known only at the end.
 */
internal class OpusFile(file: FileChannel, private val channels: Int, private val serial: Int = Random.nextInt()) : PacketFile {
    private class HeldPacket(val bytes: ByteArray, val end: Long)

    private class Stream(val codec: OpusCodec, val pages: OggPageWriter)

    private val out = Channels.newOutputStream(file)
    private var stream: Stream? = null
    private var held: HeldPacket? = null

    override fun start(header: ByteArray): Int {
        val idPacket = idPacketOf(header)
        val codec = orEncodeFailure { OpusCodec(idPacket) }
        val given = idPacket[CHANNELS_OFFSET].toInt()
        if (given != channels) throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The Opus encoder writes $given channels, not $channels")
        // Each on a page of its own, at the time 0.
        val headerPages = OggPageWriter(out, serial, sequence = 0, samplesPerPage = 0)
        headerPages.add(idPacket, granuleAfter = 0, isLast = false)
        headerPages.add(emptyTags(), granuleAfter = 0, isLast = false)
        stream = Stream(codec, OggPageWriter(out, serial, OpusCodec.HEADER_PACKETS, RATE_HZ / PAGES_PER_SECOND))
        return codec.preSkip
    }

    override fun framesOf(packet: ByteBuffer): Int = orEncodeFailure {
        if (!packet.hasRemaining()) throw TrimCutException("An empty packet")
        fun byteAt(offset: Int) = if (offset < packet.remaining()) packet.get(packet.position() + offset).toInt() and 0xFF else 0
        started().codec.samplesOf(OggCodec.PacketStart(byteAt(0), byteAt(1)), before = null)
    }

    override fun add(packet: ByteBuffer, startFrame: Long) {
        writeHeld()
        val end = startFrame + framesOf(packet)
        held = HeldPacket(ByteArray(packet.remaining()).also { packet.get(it) }, end)
    }

    override fun finish(songFrames: Long) = writeHeld(songFrames)

    /** The time of a page counts the silence in front too. With [songEnd] it is the last packet. */
    private fun writeHeld(songEnd: Long? = null) {
        val packet = held ?: return
        val stream = started()
        orEncodeFailure { stream.pages.add(packet.bytes, stream.codec.preSkip + (songEnd ?: packet.end), isLast = songEnd != null) }
        held = null
    }

    private fun started() = checkNotNull(stream) { "The Opus file was not started" }

    /**
     * The "OpusHead" packet. Android's encoder gives it in a list of its own: each entry has a name of 8 bytes, a length of
     * 8 bytes in the phone's byte order, and that many bytes. "OpusHead" is in the first one.
     */
    private fun idPacketOf(header: ByteArray): ByteArray {
        if (!header.startsWith(ANDROID_LIST_MARK)) return checkedId(header)
        val list = ByteBuffer.wrap(header, ANDROID_LIST_MARK.length, header.size - ANDROID_LIST_MARK.length).order(ByteOrder.nativeOrder())
        val length = if (list.remaining() >= Long.SIZE_BYTES) list.getLong() else -1
        if (length !in 0..list.remaining()) throw noOpusHeader()
        return checkedId(ByteArray(length.toInt()).also { list.get(it) })
    }

    private fun checkedId(packet: ByteArray): ByteArray = if (packet.startsWith(OpusCodec.ID_MARK)) packet else throw noOpusHeader()

    private fun ByteArray.startsWith(mark: String) = size >= mark.length && mark.indices.all { this[it].toInt() == mark[it].code }

    private fun noOpusHeader() = SongEncodeException(Reason.ENCODER_FAILED, "The Opus encoder's header is not one of Opus")

    /** The file must have this packet. The tags themselves come later, as in every other kind of file. */
    private fun emptyTags(): ByteArray {
        val mark = "OpusTags".toByteArray(Charsets.US_ASCII)
        val writtenBy = "Suzu".toByteArray(Charsets.US_ASCII)
        return ByteBuffer.allocate(mark.size + Int.SIZE_BYTES + writtenBy.size + Int.SIZE_BYTES).order(ByteOrder.LITTLE_ENDIAN)
            .put(mark).putInt(writtenBy.size).put(writtenBy).putInt(0).array()
    }

    /** The Ogg code is also the song cutter's, and reports a wrong packet as a cut that failed. */
    private inline fun <T> orEncodeFailure(work: () -> T): T = try {
        work()
    } catch (e: TrimCutException) {
        throw SongEncodeException(Reason.ENCODER_FAILED, "The Opus encoder gave something wrong: ${e.message}", e)
    }

    private companion object {
        /** Opus in Ogg always counts so many frames a second. */
        const val RATE_HZ = 48_000L

        /** Players jump to a page, so short pages keep that exact. */
        const val PAGES_PER_SECOND = 2
        const val CHANNELS_OFFSET = 9
        const val ANDROID_LIST_MARK = "AOPUSHDR"
    }
}
