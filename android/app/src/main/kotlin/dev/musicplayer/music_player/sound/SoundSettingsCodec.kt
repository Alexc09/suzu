package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.EqFilterType
import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound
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
 * The sound settings file's format: `{"version": 1, "outputs": [...]}`. Enum values are saved by
 * name, so reordering them in the bridge can't change saved settings. An entry that can't be read
 * is skipped (that output falls back to its starting settings); it never stops the others.
 */
object SoundSettingsCodec {
    private const val FORMAT_VERSION = 1

    fun encode(outputs: Collection<KnownOutput>): String {
        val list = JSONArray()
        outputs.forEach { list.put(encodeOutput(it)) }
        return JSONObject().put("version", FORMAT_VERSION).put("outputs", list).toString()
    }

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
    }

    private fun decodeSound(json: JSONObject): OutputSound {
        val points = json.getJSONArray("points")
        val filters = json.getJSONArray("autoEqFilters")
        return OutputSound(
            isEqOn = json.getBoolean("isEqOn"),
            preset = json.getString("preset"),
            bassDb = json.getDouble("bassDb"),
            trebleDb = json.getDouble("trebleDb"),
            points = (0 until points.length()).map { i ->
                val point = points.getJSONObject(i)
                EqPoint(point.getDouble("frequencyHz"), point.getDouble("gainDb"), point.getDouble("q"))
            },
            isPreampAuto = json.getBoolean("isPreampAuto"),
            preampDb = json.getDouble("preampDb"),
            autoEqId = if (json.isNull("autoEqId")) null else json.getString("autoEqId"),
            autoEqFilters = (0 until filters.length()).map { i ->
                val filter = filters.getJSONObject(i)
                EqFilter(
                    EqFilterType.valueOf(filter.getString("type")),
                    filter.getDouble("frequencyHz"),
                    filter.getDouble("gainDb"),
                    filter.getDouble("q"),
                )
            },
            isLevellingOn = json.getBoolean("isLevellingOn"),
            targetLufs = json.getDouble("targetLufs"),
        )
    }
}
