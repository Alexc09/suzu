package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer

/** Where a [PacketEncoder] puts its packets. */
internal interface PacketFile {
    /** Begins the file with the encoder's [header], and returns how many frames of silence the encoder puts in front. */
    fun start(header: ByteArray): Int

    fun framesOf(packet: ByteBuffer): Int

    /** Adds the packet whose sound begins at [startFrame] of the song: negative for the silence in front. */
    fun add(packet: ByteBuffer, startFrame: Long)

    /** Makes the file whole, with a length of [songFrames]: what the packets hold after that is not to be heard. */
    fun finish(songFrames: Long)
}
