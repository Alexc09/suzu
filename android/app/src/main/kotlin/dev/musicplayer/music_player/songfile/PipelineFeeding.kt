package dev.musicplayer.music_player.songfile

import androidx.annotation.OptIn
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.util.UnstableApi
import java.nio.ByteBuffer

/** Gives all of [input] to the steps and hands on what comes out. Fails when they take nothing, instead of trying for ever. */
@OptIn(UnstableApi::class)
internal fun AudioProcessingPipeline.feed(input: ByteBuffer, onOutput: (ByteBuffer) -> Unit) {
    check(isOperational) { "The sound steps are not set up to take sound" }
    while (input.hasRemaining()) {
        val bytesBefore = input.remaining()
        queueInput(input)
        var output = output
        val hasOutput = output.hasRemaining()
        while (output.hasRemaining()) {
            onOutput(output)
            output = this.output
        }
        check(hasOutput || input.remaining() < bytesBefore) { "The sound steps take no more sound, with $bytesBefore bytes left" }
    }
}

/** Tells the steps that no more sound comes, and hands on what they still hold. */
@OptIn(UnstableApi::class)
internal fun AudioProcessingPipeline.end(onOutput: (ByteBuffer) -> Unit) {
    if (!isOperational) return
    queueEndOfStream()
    while (!isEnded) {
        val output = output
        check(output.hasRemaining() || isEnded) { "A sound step gives nothing more but does not end" }
        if (output.hasRemaining()) onOutput(output)
    }
}
