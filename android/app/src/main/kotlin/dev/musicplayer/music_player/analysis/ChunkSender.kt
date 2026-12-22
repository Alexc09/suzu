package dev.musicplayer.music_player.analysis

/** Sends a song's decoded chunks to the callbacks of [AudioDecoder.decode], each frame once. */
internal class ChunkSender(
    private val onFormat: (DecodedFormat) -> Unit,
    private val onMono: (FloatArray, Int) -> Unit,
    private val onInterleaved: InterleavedChunk?,
) {
    private var isFormatSent = false
    private var sentFrames = 0L
    private var framesToSkip = 0L
    private var mono = FloatArray(0)

    /** The last chunk's sample rate; 0 before the first one. */
    var sampleRate = 0
        private set

    /** Only the first call is sent on. */
    fun sendFormat(sampleRate: Int, durationUs: Long?) {
        if (isFormatSent) return
        isFormatSent = true
        onFormat(DecodedFormat(sampleRate, durationUs?.let { it * sampleRate / MICROS_PER_SECOND }))
    }

    /** The song comes again from its start: what was already sent is left out. */
    fun skipWhatWasSent() {
        framesToSkip = sentFrames
    }

    fun send(chunk: DecodedChunk) {
        val skipped = minOf(framesToSkip, chunk.frames.toLong()).toInt()
        framesToSkip -= skipped
        val frames = chunk.frames - skipped
        if (frames == 0) return
        val channels = chunk.channels
        val samples = if (skipped == 0) chunk.samples else chunk.samples.copyOfRange(skipped * channels, chunk.frames * channels)
        if (mono.size < frames) mono = FloatArray(frames)
        onInterleaved?.invoke(samples, frames, channels)
        AudioDecoder.mixToMono(samples, frames, channels, mono)
        onMono(mono, frames)
        sentFrames += frames
        sampleRate = chunk.sampleRate
    }

    private companion object {
        const val MICROS_PER_SECOND = 1_000_000L
    }
}
