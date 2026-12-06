package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.AnalysedSong
import dev.musicplayer.music_player.analysis.AnalysisTimings
import dev.musicplayer.music_player.analysis.LanguageGuess
import dev.musicplayer.music_player.analysis.SongAnalysis
import dev.musicplayer.music_player.analysis.SongExtras
import dev.musicplayer.music_player.analysis.TempoKey
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream

/**
 * Turns an [AnalysedSong] into bytes for [AnalysisInbox] and back. Version 3 added loudness after
 * the BPM and key; version 2 added language, BPM and key and fill-ins (no tags). Files saved by
 * older versions still read (results can wait on disk across an app update): version 2 files with
 * no loudness (version 0, so the song gets a loudness fill-in later), version 1 files (tags only)
 * with no extras.
 */
object SongAnalysisCodec {
    /** Bump when the layout changes; files of unknown versions are dropped as unreadable. */
    private const val FORMAT_VERSION = 3
    private const val NO_LOUDNESS_VERSION = 2
    private const val TAGS_ONLY_VERSION = 1

    fun encode(song: AnalysedSong): ByteArray {
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).use { out ->
            out.writeInt(FORMAT_VERSION)
            writeExtras(out, song.extras)
            out.writeBoolean(song.tags != null)
            song.tags?.let { writeTags(out, it) }
        }
        return bytes.toByteArray()
    }

    /** Throws [IllegalArgumentException] for bytes of an unknown format version. */
    fun decode(bytes: ByteArray): AnalysedSong = DataInputStream(ByteArrayInputStream(bytes)).use { input ->
        when (val version = input.readInt()) {
            TAGS_ONLY_VERSION -> AnalysedSong(readTags(input), SongExtras(), extrasMs = 0)
            NO_LOUDNESS_VERSION, FORMAT_VERSION -> {
                val extras = readExtras(input, hasLoudness = version == FORMAT_VERSION)
                val tags = if (input.readBoolean()) readTags(input) else null
                AnalysedSong(tags, extras, extrasMs = 0)
            }
            else -> throw IllegalArgumentException("Result format $version, expected $FORMAT_VERSION")
        }
    }

    private fun writeExtras(out: DataOutputStream, extras: SongExtras) {
        out.writeInt(extras.languageVersion)
        out.writeBoolean(extras.language != null)
        extras.language?.let {
            out.writeUTF(it.code)
            out.writeDouble(it.probability)
        }
        out.writeInt(extras.tempoKeyVersion)
        out.writeBoolean(extras.tempoKey != null)
        extras.tempoKey?.let {
            out.writeDouble(it.bpm)
            out.writeDouble(it.bpmConfidence)
            out.writeUTF(it.key)
            out.writeDouble(it.keyStrength)
        }
        out.writeInt(extras.loudnessVersion)
        out.writeBoolean(extras.loudnessLufs != null)
        extras.loudnessLufs?.let(out::writeDouble)
    }

    private fun readExtras(input: DataInputStream, hasLoudness: Boolean): SongExtras {
        val languageVersion = input.readInt()
        val language = if (input.readBoolean()) LanguageGuess(input.readUTF(), input.readDouble()) else null
        val tempoKeyVersion = input.readInt()
        val tempoKey = if (input.readBoolean()) {
            TempoKey(bpm = input.readDouble(), bpmConfidence = input.readDouble(), key = input.readUTF(), keyStrength = input.readDouble())
        } else {
            null
        }
        if (!hasLoudness) return SongExtras(languageVersion, language, tempoKeyVersion, tempoKey)
        val loudnessVersion = input.readInt()
        val loudnessLufs = if (input.readBoolean()) input.readDouble() else null
        return SongExtras(languageVersion, language, tempoKeyVersion, tempoKey, loudnessVersion, loudnessLufs)
    }

    private fun writeTags(out: DataOutputStream, analysis: SongAnalysis) {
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

    private fun readTags(input: DataInputStream): SongAnalysis {
        val embedding = FloatArray(input.readInt()) { input.readFloat() }
        val styles = List(input.readInt()) { input.readUTF() to input.readDouble() }
        val hasVocals = input.readBoolean()
        val values = DoubleArray(SCORE_COUNT) { input.readDouble() }
        val instruments = LinkedHashMap<String, Double>()
        repeat(input.readInt()) { instruments[input.readUTF()] = input.readDouble() }
        return SongAnalysis(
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
