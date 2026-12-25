package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer
import java.nio.ByteOrder

/** What goes wrong in a [MadeUpPacketCodec]. */
enum class PacketFault { NONE, HANGS, NEVER_ENDS, ENDS_EARLY, NO_HEADER, LOSES_PACKETS }

/**
 * Makes packets that hold their samples as they are, and behaves like an AAC encoder: [silenceInFront] frames come first,
 * a packet comes once it is full, and the last one is filled up with silence. With [keepsEnd] it never gives back the
 * sound that is still in it, which is as much as it put in front. All packets come in one buffer that is used again.
 */
class MadeUpPacketCodec(
    private val channels: Int,
    silenceInFront: Int,
    private val header: ByteArray,
    private val fault: PacketFault = PacketFault.NONE,
    private val keepsEnd: Boolean = false,
    /** Now and then a minute passes inside a wait, as when Android freezes the app. */
    private val isFrozenAtTimes: Boolean = false,
) : SoundCodec {
    private val input = ByteBuffer.allocateDirect(INPUT_FRAMES * channels * Short.SIZE_BYTES).order(ByteOrder.nativeOrder())
    private val output = ByteBuffer.allocate(PACKET_FRAMES * channels * Short.SIZE_BYTES)
    private val held = ArrayDeque<Short>().apply { repeat(silenceInFront * channels) { add(0) } }
    private var isHeaderGiven = fault == PacketFault.NO_HEADER
    private var isEndQueued = false
    private var packets = 0
    private var inputCalls = 0
    var closed = 0
        private set

    /** Only moves when somebody waits, so a test of a hanging encoder takes no time. */
    var nowNs = 0L
        private set

    override fun freeInput(waitUs: Long): ByteBuffer? {
        check(closed == 0 && !isEndQueued) { "Input after the end" }
        if (fault == PacketFault.HANGS || isPacketFull()) {
            nowNs += waitUs * 1_000
            return null
        }
        if (isFrozenAtTimes && ++inputCalls % 5 == 0) {
            nowNs += 60_000_000_000
            return null
        }
        return input.apply { clear() }
    }

    override fun queue(bytes: Int, timeUs: Long, isEnd: Boolean) {
        check(input.flip().limit() == bytes) { "$bytes bytes announced, ${input.limit()} put in" }
        while (input.hasRemaining()) held += input.getShort()
        isEndQueued = isEnd
    }

    override fun takeOutput(waitUs: Long, onBytes: (ByteBuffer, Boolean) -> Unit): SoundCodec.Output {
        check(closed == 0) { "Used after close" }
        if (!isHeaderGiven) {
            isHeaderGiven = true
            onBytes(ByteBuffer.wrap(header), true)
            return SoundCodec.Output.SOME
        }
        if (fault == PacketFault.ENDS_EARLY && packets == 2) return SoundCodec.Output.END
        val isLastOne = isEndQueued && held.isNotEmpty() && !keepsEnd
        if (isPacketFull() || isLastOne) {
            packets++
            output.clear()
            while (output.hasRemaining()) output.putShort(held.removeFirstOrNull() ?: 0)
            output.flip()
            if (fault != PacketFault.LOSES_PACKETS || packets % 2 == 0) onBytes(output, false)
            return SoundCodec.Output.SOME
        }
        if (isEndQueued && fault != PacketFault.NEVER_ENDS) return SoundCodec.Output.END
        nowNs += waitUs * 1_000
        return SoundCodec.Output.NOTHING_YET
    }

    override fun close() {
        closed++
    }

    private fun isPacketFull() = held.size >= PACKET_FRAMES * channels

    companion object {
        const val PACKET_FRAMES = 1_024
        private const val INPUT_FRAMES = 2_048
    }
}
