package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * An encoder that only counts what it gets, and gives the packets of [packetAt] for it: one for each [packetFrames] frames,
 * and one more at the end, as Android's Opus encoder does. All packets come in one buffer that is used again.
 */
class ReplayedPacketCodec(
    private val channels: Int,
    private val header: ByteArray,
    private val packetFrames: Int,
    private val packetAt: (index: Int) -> ByteArray,
) : SoundCodec {
    private val input = ByteBuffer.allocateDirect(INPUT_BYTES).order(ByteOrder.nativeOrder())
    private val output = ByteBuffer.allocate(MOST_PACKET_BYTES)
    private var framesIn = 0L
    private var given = 0
    private var isHeaderGiven = false
    private var isEndQueued = false

    override fun freeInput(waitUs: Long): ByteBuffer = input.apply { clear() }

    override fun queue(bytes: Int, timeUs: Long, isEnd: Boolean) {
        framesIn += bytes / (channels * Short.SIZE_BYTES)
        isEndQueued = isEnd
    }

    override fun takeOutput(waitUs: Long, onBytes: (ByteBuffer, Boolean) -> Unit): SoundCodec.Output {
        if (!isHeaderGiven) {
            isHeaderGiven = true
            onBytes(ByteBuffer.wrap(header), true)
            return SoundCodec.Output.SOME
        }
        val ready = framesIn / packetFrames + if (isEndQueued) 1 else 0
        if (given >= ready) return if (isEndQueued) SoundCodec.Output.END else SoundCodec.Output.NOTHING_YET
        output.clear()
        output.put(packetAt(given++)).flip()
        onBytes(output, false)
        return SoundCodec.Output.SOME
    }

    override fun close() = Unit

    private companion object {
        const val INPUT_BYTES = 3_840
        const val MOST_PACKET_BYTES = 4_000
    }
}
