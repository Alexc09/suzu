package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.AnalysisTimings
import dev.musicplayer.music_player.analysis.SongAnalysis
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream

/** Turns a [SongAnalysis] into bytes for [AnalysisInbox] and back. */
object SongAnalysisCodec {
    /** Bump when the layout changes; older files are then dropped as unreadable. */
    private const val FORMAT_VERSION = 1

    fun encode(analysis: SongAnalysis): ByteArray {
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).use { out ->
            out.writeInt(FORMAT_VERSION)
            out.writeInt(analysis.embedding.size)
            analysis.embedding.forEach(out::writeFloat)
            out.writeInt(analysis.styles.size)
            analysis.styles.forEach { (label, score) ->
                out.writeUTF(label)
                out.writeDouble(score)
            }
            out.writeBoolean(analysis.hasVocals)
            listOf(
                analysis.voiceProbability, analysis.danceability, analysis.moodHappy, analysis.moodSad,
                analysis.moodRelaxed, analysis.moodAggressive, analysis.party, analysis.acoustic, analysis.electronic,
            ).forEach(out::writeDouble)
            out.writeInt(analysis.instrumentScores.size)
            analysis.instrumentScores.forEach { (label, score) ->
                out.writeUTF(label)
                out.writeDouble(score)
            }
            out.writeInt(analysis.sampleRate)
            out.writeLong(analysis.audioDurationMs)
            out.writeInt(analysis.patchCount)
            with(analysis.timings) { listOf(decodeMs, resampleMelMs, effnetMs, headsMs) }.forEach(out::writeLong)
        }
        return bytes.toByteArray()
    }

    /** Throws [IllegalArgumentException] for bytes of another format version. */
    fun decode(bytes: ByteArray): SongAnalysis = DataInputStream(ByteArrayInputStream(bytes)).use { input ->
        val version = input.readInt()
        require(version == FORMAT_VERSION) { "Result format $version, expected $FORMAT_VERSION" }
        val embedding = FloatArray(input.readInt()) { input.readFloat() }
        val styles = List(input.readInt()) { input.readUTF() to input.readDouble() }
        val hasVocals = input.readBoolean()
        val values = DoubleArray(SCORE_COUNT) { input.readDouble() }
        val instruments = LinkedHashMap<String, Double>()
        repeat(input.readInt()) { instruments[input.readUTF()] = input.readDouble() }
        SongAnalysis(
            embedding = embedding,
            styles = styles,
            hasVocals = hasVocals,
            voiceProbability = values[0],
            danceability = values[1],
            moodHappy = values[2],
            moodSad = values[3],
            moodRelaxed = values[4],
            moodAggressive = values[5],
            party = values[6],
            acoustic = values[7],
            electronic = values[8],
            instrumentScores = instruments,
            sampleRate = input.readInt(),
            audioDurationMs = input.readLong(),
            patchCount = input.readInt(),
            timings = AnalysisTimings(input.readLong(), input.readLong(), input.readLong(), input.readLong()),
        )
    }

    private const val SCORE_COUNT = 9
}
