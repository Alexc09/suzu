package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.bridge.SoundOutput
import dev.musicplayer.music_player.bridge.SoundOutputKind
import dev.musicplayer.music_player.bridge.SoundState
import java.io.File
import java.io.IOException

/**
 * Every output's sound settings, the devices the phone has played on and the effects (one set for
 * all outputs), in one JSON file
 * (written to a temporary file, then renamed, so a crash never leaves half a file). Read once
 * when created. Kotlin owns these settings because the playback service applies them, and
 * switches them when the output changes, also while Flutter is not running.
 *
 * Outputs never saved play with [DefaultOutputSounds]. All methods are thread safe.
 */
class SoundSettingsStore(private val file: File, private val nowMs: () -> Long) {
    private val outputs: MutableMap<String, KnownOutput>
    private var effects: SoundEffects

    /** The last write failed (a full phone): memory has what the file lacks, and the next write saves it. */
    private var isFileBehind = false

    init {
        val text = if (file.exists()) file.readText() else ""
        outputs = SoundSettingsCodec.decode(text).associateByTo(LinkedHashMap()) { it.id }
        effects = SoundSettingsCodec.decodeEffects(text)
    }

    /** When each forgotten device last connected, so Undo puts it back in its place. */
    private val forgottenConnectedMs = HashMap<String, Long>()

    @Synchronized
    fun soundOf(outputId: String): OutputSound = outputs[outputId]?.sound ?: DefaultOutputSounds.forOutput(outputId)

    @Synchronized
    fun effects(): SoundEffects = effects

    @Synchronized
    fun saveEffects(effects: SoundEffects) {
        if (effects == this.effects && !isFileBehind) return
        this.effects = effects
        write()
    }

    /**
     * Notes that music now plays on [output]. A Bluetooth or other device seen for the first time
     * gets the new-device settings and counts as new until Flutter saves it.
     */
    @Synchronized
    fun onConnected(output: DetectedOutput) {
        noteConnected(output)
        write()
    }

    private fun noteConnected(output: DetectedOutput) {
        val known = outputs[output.id]
        outputs[output.id] = known?.copy(lastConnectedMs = nowMs()) ?: KnownOutput(
            id = output.id,
            name = output.name,
            kind = output.kind,
            isNew = !OutputRules.isFixed(output.id),
            lastConnectedMs = nowMs(),
            sound = DefaultOutputSounds.forOutput(output.id),
        )
    }

    /** Saves one output's settings (and brings a forgotten device back). It is no longer new. When it throws, they are kept in memory. */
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
    fun exportJson(): String = SoundSettingsCodec.encode(outputs.values, effects)

    /**
     * Replaces every output's settings and the effects with [text] (from [exportJson], maybe on
     * another phone). Text from before there were effects switches them off. [playingOn], the output
     * music plays on now, stays known, with its starting settings when [text] does not have it.
     * Changes nothing when it throws: IllegalArgumentException when [text] is not a sound settings
     * file, IOException when it can't be saved.
     */
    @Synchronized
    fun replaceAll(text: String, playingOn: DetectedOutput) {
        val restored = SoundSettingsCodec.decodeStrict(text)
        val outputsBefore = outputs.toMap()
        val effectsBefore = effects
        val wasFileBehind = isFileBehind
        outputs.clear()
        restored.forEach { outputs[it.id] = it }
        noteConnected(playingOn)
        effects = SoundSettingsCodec.decodeEffects(text)
        try {
            write()
        } catch (e: Exception) {
            // Else a later save would write what the caller was told is not there.
            outputs.clear()
            outputs.putAll(outputsBefore)
            effects = effectsBefore
            isFileBehind = wasFileBehind
            throw e
        }
        forgottenConnectedMs.clear()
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

    private fun write() {
        isFileBehind = true
        val temporary = File(file.parentFile, file.name + TEMPORARY_SUFFIX)
        temporary.writeText(SoundSettingsCodec.encode(outputs.values, effects))
        if (!temporary.renameTo(file)) throw IOException("Could not replace ${file.name}")
        isFileBehind = false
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
