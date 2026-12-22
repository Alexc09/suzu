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
        /**
         * The types with a small packet for every 20 ms or so. FLAC and WAV have few big ones: reading
         * them side by side was not faster on the emulator. Vorbis has small ones, but Android gives the
         * first two packets of every Ogg page the same time, so [SideBySideReader] would always give up.
         */
        private val SPLIT_TYPES = setOf(MediaFormat.MIMETYPE_AUDIO_AAC, MediaFormat.MIMETYPE_AUDIO_OPUS)

        /** Samples (all channels) in one section at most, 4 MB: sections of songs with a high sample rate are shorter. */
        private const val MOST_SECTION_SAMPLES = 1_000_000L

        /** Shorter sections than this would mostly be spent on starting decoders. */
        private const val LEAST_SECTION_US = 6_000_000L

        /** Decoders left for the player (two songs at once while they fade into each other). */
        private const val LEFT_FOR_PLAYBACK = 2
        private const val MICROS_PER_SECOND = 1_000_000L

        /** Null: read the song from start to end. [mostInstances]: how many decoders of a type Android can open. */
        fun of(settings: SideBySideSettings, facts: TrackFacts, mostInstances: (String) -> Int = ::mostInstancesOf): SideBySidePlan? {
            if (facts.mime !in SPLIT_TYPES) return null
            // Android goes through a whole raw .aac (ADTS) file each time it opens one, so once per section.
            if (facts.mime == MediaFormat.MIMETYPE_AUDIO_AAC && !facts.isMp4) return null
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
