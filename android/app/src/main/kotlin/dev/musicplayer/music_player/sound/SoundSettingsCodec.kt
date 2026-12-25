package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.EqFilterType
import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.bridge.SoundOutputKind
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/** An output the phone has played on, with its settings and when it last connected. */
data class KnownOutput(
    val id: String,
    val name: String,
    val kind: SoundOutputKind,
    val isNew: Boolean,
    val lastConnectedMs: Long,
    val sound: OutputSound,
)

/**
 * The sound settings file's format: `{"version": 1, "outputs": [...], "effects": {...}}`
 * (files from before the effects have no `effects`, and from before the effects' own settings no
 * `effects.settings`). Enum values are saved by
 * name, so reordering them in the bridge can't change saved settings. An entry that can't be read
 * is skipped (that output falls back to its starting settings); it never stops the others.
 */
object SoundSettingsCodec {
    private const val FORMAT_VERSION = 1
    private const val FULL_PERCENT = 100L

    // The app's sliders stay inside these. A backup from somebody else may say anything: without limits it could play
    // quiet music at full loudness, or silence, at every start.
    private val GAIN_DB = -12.0..12.0
    private val PREAMP_DB = -15.0..6.0
    private val FREQUENCY_HZ = 20.0..20_000.0
    private val TARGET_LUFS = -30.0..-8.0

    /** Wider than the slider: the headphone corrections go further. */
    private val Q = 0.1..20.0
    private val HEADPHONE_GAIN_DB = -24.0..24.0
    private const val MOST_FILTERS = 32

    /** A new phone's effects. The room is the design's first one. */
    val NO_EFFECTS = SoundEffects(
        isOn = false, reverb = 0, room = ReverbRoom.STAGE, delay = 0, chorus = 0, flanger = 0, lowerVocals = 0, stereoWidth = 0, lofi = 0,
        compressor = 0, eightD = 0, filter = 0, phaser = 0, settings = emptyMap(),
    )

    fun encode(outputs: Collection<KnownOutput>, effects: SoundEffects): String {
        val list = JSONArray()
        outputs.forEach { list.put(encodeOutput(it)) }
        return JSONObject()
            .put("version", FORMAT_VERSION)
            .put("outputs", list)
            .put("effects", encodeEffects(effects))
            .toString()
    }

    /** The effects in [text]; off when it has none or they can't be read. */
    fun decodeEffects(text: String): SoundEffects {
        return try {
            val json = JSONObject(text).getJSONObject("effects")
            fun percent(name: String, lowest: Long = 0) = json.getLong(name).coerceIn(lowest, FULL_PERCENT)

            // Files from before these effects have no key: off.
            fun newPercent(name: String) = json.optLong(name, 0).coerceIn(0, FULL_PERCENT)
            SoundEffects(
                isOn = json.getBoolean("isOn"),
                reverb = percent("reverb"),
                room = ReverbRoom.valueOf(json.getString("room")),
                delay = percent("delay"),
                chorus = percent("chorus"),
                flanger = percent("flanger"),
                lowerVocals = percent("lowerVocals"),
                stereoWidth = percent("stereoWidth", lowest = -FULL_PERCENT),
                lofi = percent("lofi"),
                compressor = newPercent("compressor"),
                eightD = newPercent("eightD"),
                filter = newPercent("filter"),
                phaser = newPercent("phaser"),
                settings = decodeSettings(json.optJSONObject("settings")),
            )
        } catch (e: JSONException) {
            NO_EFFECTS
        } catch (e: IllegalArgumentException) {
            NO_EFFECTS // an unknown room
        }
    }

    /** A file without settings (from before them) means every one standard; unknown names are dropped. */
    private fun decodeSettings(json: JSONObject?): Map<String, Double> {
        if (json == null) return emptyMap()
        val read = json.keys().asSequence().mapNotNull { key -> (json.opt(key) as? Number)?.let { key to it.toDouble() } }.toMap()
        return EngineSetting.known(read)
    }

    private fun encodeEffects(effects: SoundEffects): JSONObject = JSONObject()
        .put("isOn", effects.isOn)
        .put("reverb", effects.reverb)
        .put("room", effects.room.name)
        .put("delay", effects.delay)
        .put("chorus", effects.chorus)
        .put("flanger", effects.flanger)
        .put("lowerVocals", effects.lowerVocals)
        .put("stereoWidth", effects.stereoWidth)
        .put("lofi", effects.lofi)
        .put("compressor", effects.compressor)
        .put("eightD", effects.eightD)
        .put("filter", effects.filter)
        .put("phaser", effects.phaser)
        .put("settings", JSONObject(EngineSetting.known(effects.settings)))

    /** The outputs in [text]; empty for an empty or unreadable file. */
    fun decode(text: String): List<KnownOutput> {
        val list = try {
            JSONObject(text).optJSONArray("outputs") ?: return emptyList()
        } catch (e: JSONException) {
            return emptyList()
        }
        return (0 until list.length()).mapNotNull { index ->
            try {
                decodeOutput(list.getJSONObject(index))
            } catch (e: JSONException) {
                null
            } catch (e: IllegalArgumentException) {
                null // an unknown enum name
            }
        }
    }

    /**
     * Like [decode], but throws IllegalArgumentException when [text] is not a sound settings file
     * at all (not JSON, no `outputs` list, or a newer format), so a restore never wipes the
     * settings with nothing. Entries that can't be read are still skipped.
     */
    fun decodeStrict(text: String): List<KnownOutput> {
        val json = try {
            JSONObject(text)
        } catch (e: JSONException) {
            throw IllegalArgumentException("Sound settings are not JSON", e)
        }
        require(json.optInt("version", 0) in 1..FORMAT_VERSION) { "Unknown sound settings version" }
        requireNotNull(json.optJSONArray("outputs")) { "Sound settings have no outputs list" }
        return decode(text)
    }

    private fun encodeOutput(output: KnownOutput): JSONObject = JSONObject()
        .put("id", output.id)
        .put("name", output.name)
        .put("kind", output.kind.name)
        .put("isNew", output.isNew)
        .put("lastConnectedMs", output.lastConnectedMs)
        .put("sound", encodeSound(output.sound))

    private fun decodeOutput(json: JSONObject) = KnownOutput(
        id = json.getString("id"),
        name = json.getString("name"),
        kind = SoundOutputKind.valueOf(json.getString("kind")),
        isNew = json.getBoolean("isNew"),
        lastConnectedMs = json.getLong("lastConnectedMs"),
        sound = decodeSound(json.getJSONObject("sound")),
    )

    private fun encodeSound(sound: OutputSound): JSONObject {
        val points = JSONArray()
        sound.points.forEach {
            points.put(JSONObject().put("frequencyHz", it.frequencyHz).put("gainDb", it.gainDb).put("q", it.q))
        }
        val autoEqFilters = JSONArray()
        sound.autoEqFilters.forEach {
            autoEqFilters.put(
                JSONObject().put("type", it.type.name).put("frequencyHz", it.frequencyHz)
                    .put("gainDb", it.gainDb).put("q", it.q),
            )
        }
        return JSONObject()
            .put("isEqOn", sound.isEqOn)
            .put("preset", sound.preset)
            .put("bassDb", sound.bassDb)
            .put("trebleDb", sound.trebleDb)
            .put("points", points)
            .put("isPreampAuto", sound.isPreampAuto)
            .put("preampDb", sound.preampDb)
            .put("autoEqId", sound.autoEqId ?: JSONObject.NULL)
            .put("autoEqFilters", autoEqFilters)
            .put("isLevellingOn", sound.isLevellingOn)
            .put("targetLufs", sound.targetLufs)
            .put("isSofteningOn", sound.isSofteningOn)
    }

    /** Throws JSONException when it is missing or no real number. */
    private fun JSONObject.numberIn(name: String, range: ClosedFloatingPointRange<Double>): Double {
        val number = getDouble(name)
        if (!number.isFinite()) throw JSONException("$name is not a number")
        return number.coerceIn(range)
    }

    private fun decodeSound(json: JSONObject): OutputSound {
        val points = json.getJSONArray("points")
        val filters = json.getJSONArray("autoEqFilters")
        return OutputSound(
            isEqOn = json.getBoolean("isEqOn"),
            preset = json.getString("preset"),
            bassDb = json.numberIn("bassDb", GAIN_DB),
            trebleDb = json.numberIn("trebleDb", GAIN_DB),
            points = (0 until minOf(points.length(), MOST_FILTERS)).map { i ->
                val point = points.getJSONObject(i)
                EqPoint(point.numberIn("frequencyHz", FREQUENCY_HZ), point.numberIn("gainDb", GAIN_DB), point.numberIn("q", Q))
            },
            isPreampAuto = json.getBoolean("isPreampAuto"),
            preampDb = json.numberIn("preampDb", PREAMP_DB),
            autoEqId = if (json.isNull("autoEqId")) null else json.getString("autoEqId"),
            autoEqFilters = (0 until minOf(filters.length(), MOST_FILTERS)).map { i ->
                val filter = filters.getJSONObject(i)
                EqFilter(
                    EqFilterType.valueOf(filter.getString("type")),
                    filter.numberIn("frequencyHz", FREQUENCY_HZ),
                    filter.numberIn("gainDb", HEADPHONE_GAIN_DB),
                    filter.numberIn("q", Q),
                )
            },
            isLevellingOn = json.getBoolean("isLevellingOn"),
            targetLufs = json.numberIn("targetLufs", TARGET_LUFS),
            // Files from before it have no key: off.
            isSofteningOn = json.optBoolean("isSofteningOn", false),
        )
    }
}
