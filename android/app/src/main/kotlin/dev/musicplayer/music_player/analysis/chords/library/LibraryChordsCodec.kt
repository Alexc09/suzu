package dev.musicplayer.music_player.analysis.chords.library

import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.SongChord
import dev.musicplayer.music_player.analysis.chords.SongChords
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.IOException

/** One song's chords on their way to Flutter. [durationMs]: the song's length when its analysis started. */
data class LibraryChordsResult(val model: ChordModel, val durationMs: Long, val chords: SongChords)

/** [LibraryChordsResult] as the bytes of its file. */
object LibraryChordsCodec {
    private const val FORMAT = 1
    private const val NONE = -1

    fun encode(result: LibraryChordsResult): ByteArray {
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).use { out ->
            out.writeByte(FORMAT)
            out.writeUTF(result.model.name)
            out.writeLong(result.durationMs)
            out.writeByte(result.chords.keyPitchClass ?: NONE)
            out.writeBoolean(result.chords.isMinorKey)
            out.writeInt(result.chords.beatsMs.size)
            result.chords.beatsMs.forEach(out::writeLong)
            out.writeInt(result.chords.chords.size)
            for (chord in result.chords.chords) {
                out.writeLong(chord.startMs)
                out.writeLong(chord.endMs)
                out.writeByte(chord.root ?: NONE)
                out.writeUTF(chord.quality)
                out.writeByte(chord.bass ?: NONE)
            }
        }
        return bytes.toByteArray()
    }

    /** Null for a damaged file or one of another format: the song then has no chords and can be done again. */
    fun decode(bytes: ByteArray): LibraryChordsResult? =
        try {
            DataInputStream(ByteArrayInputStream(bytes)).use { input ->
                if (input.readByte().toInt() != FORMAT) return null
                val model = ChordModel.valueOf(input.readUTF())
                val durationMs = input.readLong()
                val key = input.readPitchClass()
                val isMinor = input.readBoolean()
                val beats = List(input.readInt()) { input.readLong() }
                val chords = List(input.readInt()) {
                    SongChord(input.readLong(), input.readLong(), input.readPitchClass(), input.readUTF(), input.readPitchClass())
                }
                LibraryChordsResult(model, durationMs, SongChords(chords, beats, key, isMinor))
            }
        } catch (e: IOException) {
            null
        } catch (e: IllegalArgumentException) {
            null
        }

    private fun DataInputStream.readPitchClass(): Int? = readByte().toInt().takeIf { it != NONE }
}
