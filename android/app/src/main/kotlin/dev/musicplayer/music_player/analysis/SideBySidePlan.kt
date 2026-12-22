package dev.musicplayer.music_player.analysis

import android.content.res.AssetManager
import android.media.MediaCodecList
import android.media.MediaFormat
import java.io.IOException
import org.json.JSONException
import org.json.JSONObject

/** How many platform decoders read one song at once (1: one read from start to end), each [sectionSeconds] at a time. */
data class SideBySideSettings(val decoders: Int = 3, val sectionSeconds: Int = 10) {
    companion object {
        private const val TUNING_FILE = "flutter_assets/assets/config/tuning.json"
        private val DECODERS = 1..8
        private val SECTION_SECONDS = 5..60

        /** From the app's tuning.json. Read here, as the analysis also runs while Flutter does not. */
        fun fromAssets(assets: AssetManager): SideBySideSettings = try {
            parse(assets.open(TUNING_FILE).bufferedReader().use { it.readText() })
        } catch (e: IOException) {
            SideBySideSettings()
        }

        /** A missing or out-of-range number gives its default. */
        fun parse(tuning: String): SideBySideSettings {
            val defaults = SideBySideSettings()
            val analysis = try {
                JSONObject(tuning).optJSONObject("analysis")
            } catch (e: JSONException) {
                null
            } ?: return defaults
            fun number(key: String, allowed: IntRange, default: Int) = analysis.optInt(key, default).takeIf { it in allowed } ?: default
            return SideBySideSettings(
                decoders = number("decoders", DECODERS, defaults.decoders),
                sectionSeconds = number("sectionSeconds", SECTION_SECONDS, defaults.sectionSeconds),
            )
        }
    }
}

/** How one song of [durationUs] is read side by side. */
internal class SideBySidePlan(val decoders: Int, val sectionUs: Long, val durationUs: Long) {
    companion object {
        /** Samples (all channels) in one section at most, 4 MB: sections of songs with a high sample rate are shorter. */
        private const val MOST_SECTION_SAMPLES = 1_000_000L

        /**
         * Shorter sections than this are not worth starting decoders for: a 96 kHz FLAC song in 5 s
         * sections took longer than one read.
         */
        private const val LEAST_SECTION_US = 6_000_000L

        /** Decoders left for the player (two songs at once while they fade into each other). */
        private const val LEFT_FOR_PLAYBACK = 2
        private const val MICROS_PER_SECOND = 1_000_000L

        /** Null: read the song from start to end. [mostInstances]: how many decoders of a type Android can open. */
        fun of(settings: SideBySideSettings, facts: TrackFacts, mostInstances: (String) -> Int = ::mostInstancesOf): SideBySidePlan? {
            if (facts.mime == MediaFormat.MIMETYPE_AUDIO_RAW) return null // WAV: where its chunks are cut depends on the start
            val durationUs = facts.durationUs ?: return null
            val samplesPerSecond = (facts.sampleRate ?: return null).toLong() * (facts.channels ?: return null)
            if (settings.decoders < 2 || samplesPerSecond <= 0) return null
            val sectionUs = minOf(settings.sectionSeconds * MICROS_PER_SECOND, MOST_SECTION_SAMPLES * MICROS_PER_SECOND / samplesPerSecond)
            if (sectionUs < LEAST_SECTION_US || durationUs < 2 * sectionUs) return null
            val decoders = minOf(settings.decoders, mostInstances(facts.mime) - LEFT_FOR_PLAYBACK)
            return if (decoders < 2) null else SideBySidePlan(decoders, sectionUs, durationUs)
        }

        private fun mostInstancesOf(mime: String): Int = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos
            .filter { info -> !info.isEncoder && info.supportedTypes.any { it.equals(mime, ignoreCase = true) } }
            .minOfOrNull { it.getCapabilitiesForType(mime).maxSupportedInstances } ?: 0
    }
}
