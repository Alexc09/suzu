package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.SoundOutput
import dev.musicplayer.music_player.bridge.SoundOutputKind
import dev.musicplayer.music_player.bridge.SoundState
import java.io.File
import java.io.IOException

/**
 * Every output's sound settings and the devices the phone has played on, in one JSON file
 * (written to a temporary file, then renamed, so a crash never leaves half a file). Read once
 * when created. Kotlin owns these settings because the playback service applies them, and
 * switches them when the output changes, also while Flutter is not running.
 *
 * Outputs never saved play with [DefaultOutputSounds]. All methods are thread safe.
 */
class SoundSettingsStore(private val file: File, private val nowMs: () -> Long) {
    private val outputs: MutableMap<String, KnownOutput> =
        load().associateByTo(LinkedHashMap()) { it.id }

    /** When each forgotten device last connected, so Undo puts it back in its place. */
    private val forgottenConnectedMs = HashMap<String, Long>()

    @Synchronized
    fun soundOf(outputId: String): OutputSound = outputs[outputId]?.sound ?: DefaultOutputSounds.forOutput(outputId)

    /**
     * Notes that music now plays on [output]. A Bluetooth or other device seen for the first time
     * gets the new-device settings and counts as new until Flutter saves it.
     */
    @Synchronized
    fun onConnected(output: DetectedOutput) {
        val known = outputs[output.id]
        outputs[output.id] = known?.copy(lastConnectedMs = nowMs()) ?: KnownOutput(
            id = output.id,
            name = output.name,
            kind = output.kind,
            isNew = !OutputRules.isFixed(output.id),
            lastConnectedMs = nowMs(),
            sound = DefaultOutputSounds.forOutput(output.id),
        )
        write()
    }

    /** Saves one output's settings (and brings a forgotten device back). It is no longer new. */
    @Synchronized
    fun save(output: SoundOutput) {
        val lastConnectedMs = outputs[output.id]?.lastConnectedMs
            ?: forgottenConnectedMs.remove(output.id)
            ?: nowMs()
        outputs[output.id] = KnownOutput(
            id = output.id,
            name = output.name,
            kind = output.kind,
            isNew = false,
            lastConnectedMs = lastConnectedMs,
            sound = output.sound,
        )
        write()
    }

    /** Forgets a Bluetooth or other device. The fixed outputs and the one playing now can't be. */
    @Synchronized
    fun forget(outputId: String, activeOutputId: String) {
        require(!OutputRules.isFixed(outputId)) { "The $outputId output can't be forgotten" }
        require(outputId != activeOutputId) { "$outputId plays now, so it can't be forgotten" }
        val removed = outputs.remove(outputId) ?: return
        forgottenConnectedMs[outputId] = removed.lastConnectedMs
        write()
    }

    /** The whole file's text, for a backup. */
    @Synchronized
    fun exportJson(): String = SoundSettingsCodec.encode(outputs.values)

    /**
     * Replaces every output's settings with [text] (from [exportJson], maybe on another phone).
     * Throws IllegalArgumentException, changing nothing, when [text] is not a sound settings file.
     */
    @Synchronized
    fun replaceAll(text: String) {
        val restored = SoundSettingsCodec.decodeStrict(text)
        outputs.clear()
        restored.forEach { outputs[it.id] = it }
        forgottenConnectedMs.clear()
        write()
    }

    /** Phone speaker, wired and USB first, then the other devices, most recently connected first. */
    @Synchronized
    fun state(activeOutputId: String): SoundState {
        val fixed = OutputRules.fixedOutputIds.map { id -> outputs[id]?.toSoundOutput() ?: fixedDefault(id) }
        val others = outputs.values
            .filter { !OutputRules.isFixed(it.id) }
            .sortedWith(compareByDescending<KnownOutput> { it.lastConnectedMs }.thenBy { it.id })
            .map { it.toSoundOutput() }
        return SoundState(activeOutputId, fixed + others)
    }

    private fun fixedDefault(id: String) = SoundOutput(
        id = id,
        name = "",
        kind = fixedKinds.getValue(id),
        isNew = false,
        sound = DefaultOutputSounds.forOutput(id),
    )

    private fun KnownOutput.toSoundOutput() = SoundOutput(id, name, kind, isNew, sound)

    private fun load(): List<KnownOutput> =
        if (file.exists()) SoundSettingsCodec.decode(file.readText()) else emptyList()

    private fun write() {
        val temporary = File(file.parentFile, file.name + TEMPORARY_SUFFIX)
        temporary.writeText(SoundSettingsCodec.encode(outputs.values))
        if (!temporary.renameTo(file)) throw IOException("Could not replace ${file.name}")
    }

    private companion object {
        const val TEMPORARY_SUFFIX = ".tmp"
        val fixedKinds = mapOf(
            OutputRules.PHONE_ID to SoundOutputKind.PHONE_SPEAKER,
            OutputRules.WIRED_ID to SoundOutputKind.WIRED,
            OutputRules.USB_ID to SoundOutputKind.USB,
        )
    }
}
