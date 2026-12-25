package dev.musicplayer.music_player.songfile

import android.media.MediaCodec
import android.media.MediaFormat
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Keeps the AAC packets of a short sound in memory, to decode them again. */
internal class KeptAac(private val sampleRateHz: Int, private val channels: Int) : PacketFile {
    private var header = ByteArray(0)
    private val packets = ArrayList<ByteArray>()

    override fun start(header: ByteArray): Int {
        this.header = header
        return 0
    }

    override fun framesOf(packet: ByteBuffer) = M4aFile.FRAMES_PER_PACKET

    override fun add(packet: ByteBuffer, startFrame: Long) {
        packets += ByteArray(packet.remaining()).also { packet.get(it) }
    }

    override fun finish(songFrames: Long) = Unit

    /** Interleaved, for as many [channels] as the decoder gives. */
    class Decoded(val samples: ShortArray, val channels: Int)

    /** The sound of all packets with the phone's decoder, silence and all. */
    fun decoded(): Decoded {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, sampleRateHz, channels)
        format.setByteBuffer(HEADER_KEY, ByteBuffer.wrap(header))
        val samples = ShortArray(packets.size * M4aFile.FRAMES_PER_PACKET * MOST_DECODED_CHANNELS)
        var decodedChannels = channels
        var count = 0
        val info = MediaCodec.BufferInfo()
        val codec = MediaCodec.createDecoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        try {
            codec.configure(format, null, null, 0)
            codec.start()
            var next = 0
            var idleWaits = 0
            while (true) {
                val input = if (next <= packets.size) codec.dequeueInputBuffer(0) else -1
                if (input >= 0) {
                    val packet = packets.getOrNull(next++)
                    if (packet != null) codec.getInputBuffer(input)!!.put(packet)
                    codec.queueInputBuffer(input, 0, packet?.size ?: 0, 0, if (packet == null) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
                }
                val output = codec.dequeueOutputBuffer(info, WAIT_US)
                idleWaits = if (output == MediaCodec.INFO_TRY_AGAIN_LATER && input < 0) idleWaits + 1 else 0
                if (idleWaits > MOST_IDLE_WAITS) throw IOException("The AAC decoder hangs")
                if (output == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) decodedChannels = codec.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                if (output < 0) continue
                val sound = codec.getOutputBuffer(output)!!.order(ByteOrder.nativeOrder())
                sound.limit(info.offset + info.size).position(info.offset)
                val taken = minOf(info.size / Short.SIZE_BYTES, samples.size - count)
                sound.asShortBuffer().get(samples, count, taken)
                count += taken
                codec.releaseOutputBuffer(output, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                    return Decoded(samples.copyOf(count), decodedChannels)
                }
            }
        } finally {
            codec.release()
        }
    }

    private companion object {
        const val HEADER_KEY = "csd-0"
        const val WAIT_US = 10_000L

        /** Some decoders give two channels of a mono song, as mono AAC may carry the second one in few extra bytes. */
        const val MOST_DECODED_CHANNELS = 2

        /** Of [WAIT_US]: a decoder that gives nothing for 2 s fails. */
        const val MOST_IDLE_WAITS = 200
    }
}
