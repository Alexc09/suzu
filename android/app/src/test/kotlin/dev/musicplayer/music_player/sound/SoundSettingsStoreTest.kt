package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.EqFilterType
import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.SoundOutput
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.bridge.SoundOutputKind
import java.io.IOException
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Robolectric for org.json, which plain JVM tests only have as stubs. */
@RunWith(RobolectricTestRunner::class)
class SoundSettingsStoreTest {
    @get:Rule
    val folder = TemporaryFolder()

    private var nowMs = 1_000L
    private val buds = DetectedOutput("bt:Test Buds", "Test Buds", SoundOutputKind.BLUETOOTH)
    private val car = DetectedOutput("bt:Car Kit", "Car Kit", SoundOutputKind.BLUETOOTH)
    private val hdmi = DetectedOutput("other:HDMI", "HDMI", SoundOutputKind.OTHER)

    private fun store() = SoundSettingsStore(folder.root.resolve("sound_settings.json")) { nowMs }

    @Test
    fun `the fixed outputs start with their defaults, levelling on everywhere`() {
        val outputs = store().state("phone").outputs
        assertEquals(listOf("phone", "wired", "usb"), outputs.map { it.id })
        val (phone, wired, usb) = outputs.map { it.sound }
        assertTrue(phone.isEqOn && phone.isLevellingOn)
        assertEquals("vocal", phone.preset)
        assertEquals(DefaultOutputSounds.vocalPoints, phone.points)
        assertEquals(-14.0, phone.targetLufs, 0.0)
        assertEquals(DefaultOutputSounds.flat, wired)
        assertTrue(wired.isLevellingOn && usb.isLevellingOn)
        assertFalse(usb.isEqOn)
        assertTrue(outputs.none { it.isNew } && outputs.all { it.name.isEmpty() })
    }

    @Test
    fun `a device seen for the first time starts flat and new until Flutter saves it`() {
        val store = store()
        store.onConnected(buds)
        val seen = store.state(buds.id).outputs.single { it.id == buds.id }
        assertTrue(seen.isNew)
        assertEquals("Test Buds", seen.name)
        assertEquals(SoundOutputKind.BLUETOOTH, seen.kind)
        assertEquals(DefaultOutputSounds.flat, seen.sound)

        val tuned = seen.sound.copy(bassDb = 3.0, isLevellingOn = true)
        store.save(seen.copy(sound = tuned))
        val saved = store().state(buds.id).outputs.single { it.id == buds.id } // read back from the file
        assertFalse(saved.isNew)
        assertEquals(tuned, saved.sound)

        store.onConnected(buds) // connecting again keeps the settings
        assertEquals(tuned, store.soundOf(buds.id))
    }

    @Test
    fun `fixed outputs never count as new`() {
        val store = store()
        store.onConnected(DetectedOutput("wired", "", SoundOutputKind.WIRED))
        assertFalse(store.state("wired").outputs.single { it.id == "wired" }.isNew)
    }

    @Test
    fun `other devices come after the fixed ones, most recently connected first`() {
        val store = store()
        store.onConnected(buds)
        nowMs = 2_000
        store.onConnected(hdmi)
        nowMs = 3_000
        store.onConnected(car)
        assertEquals(listOf("phone", "wired", "usb", car.id, hdmi.id, buds.id), store.state("phone").outputs.map { it.id })
        nowMs = 4_000
        store.onConnected(buds)
        assertEquals(listOf("phone", "wired", "usb", buds.id, car.id, hdmi.id), store.state("phone").outputs.map { it.id })
    }

    @Test
    fun `fixed outputs and the one playing now can't be forgotten`() {
        val store = store()
        store.onConnected(buds)
        assertThrows(IllegalArgumentException::class.java) { store.forget("phone", buds.id) }
        assertThrows(IllegalArgumentException::class.java) { store.forget("usb", buds.id) }
        assertThrows(IllegalArgumentException::class.java) { store.forget(buds.id, buds.id) }
        assertTrue(store.state("phone").outputs.any { it.id == buds.id })
    }

    @Test
    fun `forget removes a device, and saving it again (Undo) puts it back in its place`() {
        val store = store()
        store.onConnected(buds)
        nowMs = 2_000
        store.onConnected(car)
        val carOutput = store.state("phone").outputs.single { it.id == car.id }
        val budsOutput = store.state("phone").outputs.single { it.id == buds.id }
        store.forget(car.id, "phone")
        assertFalse(store().state("phone").outputs.any { it.id == car.id })

        nowMs = 9_000
        store.save(carOutput)
        assertEquals(listOf(car.id, buds.id), store.state("phone").outputs.drop(3).map { it.id })

        store.forget(buds.id, "phone")
        store.onConnected(buds) // reconnecting a forgotten device starts it fresh
        val fresh = store.state(buds.id).outputs.single { it.id == buds.id }
        assertTrue(fresh.isNew)
        assertEquals(budsOutput.sound, fresh.sound)
    }

    @Test
    fun `settings survive a round trip through the file, AutoEq filters included`() {
        val store = store()
        val sound = DefaultOutputSounds.flat.copy(
            autoEqId = "test-model",
            autoEqFilters = listOf(EqFilter(EqFilterType.HIGH_SHELF, 10_000.0, -2.5, 0.7)),
            targetLufs = -11.0,
            isSofteningOn = true,
        )
        store.save(SoundOutput("usb", "", SoundOutputKind.USB, false, sound))
        assertEquals(sound, store().soundOf("usb"))
    }

    @Test
    fun `a file or backup from before Soften loud parts has it off and keeps the rest`() {
        val sound = DefaultOutputSounds.flat.copy(bassDb = 4.0, isSofteningOn = true)
        val now = store().apply { save(SoundOutput("usb", "", SoundOutputKind.USB, false, sound)) }.exportJson()
        val before = now.replace(Regex(",?\"isSofteningOn\":(true|false)"), "")
        assertFalse(before.contains("isSofteningOn"))
        store().replaceAll(before, OutputRules.phoneOutput)
        assertEquals(sound.copy(isSofteningOn = false), store().soundOf("usb"))
    }

    @Test
    fun `an unreadable file starts from the defaults`() {
        folder.root.resolve("sound_settings.json").writeText("{not json")
        assertEquals(DefaultOutputSounds.forOutput("phone"), store().soundOf("phone"))
    }

    @Test
    fun `a backup's export replaces every output on another phone, and is saved`() {
        val oldPhone = SoundSettingsStore(folder.root.resolve("old.json")) { nowMs }
        val sound = DefaultOutputSounds.flat.copy(bassDb = 4.5, targetLufs = -18.0)
        oldPhone.save(SoundOutput(buds.id, buds.name, SoundOutputKind.BLUETOOTH, false, sound))
        val exported = oldPhone.exportJson()

        val newPhone = store()
        newPhone.onConnected(hdmi)
        newPhone.replaceAll(exported, OutputRules.phoneOutput)

        assertEquals(sound, newPhone.soundOf(buds.id))
        assertFalse(newPhone.state("phone").outputs.any { it.id == hdmi.id })
        assertEquals(sound, store().soundOf(buds.id))
    }

    @Test
    fun `the device that plays now stays known when a restored backup does not have it`() {
        val backup = store().exportJson()
        val store = store()
        store.onConnected(hdmi)
        store.save(store.state(hdmi.id).outputs.last().copy(sound = DefaultOutputSounds.flat.copy(bassDb = 4.0)))

        store.replaceAll(backup, hdmi)

        for (state in listOf(store.state(hdmi.id), store().state(hdmi.id))) {
            assertEquals(DefaultOutputSounds.flat, state.outputs.single { it.id == hdmi.id }.sound)
        }
    }

    @Test
    fun `the device that plays now gets its settings from the backup`() {
        val store = store()
        store.onConnected(buds)
        val sound = DefaultOutputSounds.flat.copy(bassDb = 4.0)
        store.save(store.state(buds.id).outputs.last().copy(sound = sound))
        val backup = store.exportJson()
        store.save(store.state(buds.id).outputs.last().copy(sound = DefaultOutputSounds.flat))

        store.replaceAll(backup, buds)

        assertEquals(sound, store.soundOf(buds.id))
    }

    @Test
    fun `text that is not a sound settings file changes nothing`() {
        val store = store()
        val sound = DefaultOutputSounds.flat.copy(trebleDb = -3.0)
        store.save(SoundOutput("wired", "", SoundOutputKind.WIRED, false, sound))
        for (text in listOf("{not json", "{\"version\": 1}", "{\"version\": 99, \"outputs\": []}")) {
            assertThrows(IllegalArgumentException::class.java) { store.replaceAll(text, OutputRules.phoneOutput) }
        }
        assertEquals(sound, store().soundOf("wired"))
    }

    private val effects = SoundEffects(
        isOn = true, reverb = 35, room = ReverbRoom.HALL, delay = 30, chorus = 5, flanger = 10, lowerVocals = 80, stereoWidth = -40, lofi = 50,
        compressor = 60, eightD = 100, filter = 45, phaser = 25,
        settings = mapOf("reverbDecay" to 6.5, "delayPingPong" to 1.0, "lofiCrackle" to 30.0, "filterCutoff" to 2500.0, "eightDSync" to 1.0),
    )

    @Test
    fun `each effect's settings are kept, and a file from before them has none`() {
        store().saveEffects(effects)
        assertEquals(effects.settings, store().effects().settings)
        val before = """{"effects": {"isOn": true, "reverb": 35, "room": "HALL", "delay": 0, "chorus": 0, "flanger": 0,
            "lowerVocals": 0, "stereoWidth": 0, "lofi": 0}}"""
        assertEquals(emptyMap<String, Double>(), SoundSettingsCodec.decodeEffects(before).settings)
        assertEquals(35L, SoundSettingsCodec.decodeEffects(before).reverb)
    }

    @Test
    fun `a file or backup from before the compressor, 8D, filter and phaser has them off`() {
        val before = """{"effects": {"isOn": true, "reverb": 35, "room": "HALL", "delay": 0, "chorus": 0, "flanger": 0,
            "lowerVocals": 0, "stereoWidth": 0, "lofi": 20}}"""
        val read = SoundSettingsCodec.decodeEffects(before)
        assertEquals(listOf(0L, 0L, 0L, 0L), listOf(read.compressor, read.eightD, read.filter, read.phaser))
        assertEquals(20L, read.lofi)
        val outOfRange = SoundSettingsCodec.decodeEffects(SoundSettingsCodec.encode(emptyList(), effects.copy(compressor = 900, phaser = -9)))
        assertEquals(100L, outOfRange.compressor)
        assertEquals(0L, outOfRange.phaser)
    }

    @Test
    fun `saved settings the app does not know, or that are no number, are dropped`() {
        val text = """{"effects": {"isOn": true, "reverb": 35, "room": "HALL", "delay": 0, "chorus": 0, "flanger": 0,
            "lowerVocals": 0, "stereoWidth": 0, "lofi": 0,
            "settings": {"reverbDecay": 2.5, "warpDrive": 9, "chorusRate": "fast", "lofiHiss": null}}}"""
        assertEquals(mapOf("reverbDecay" to 2.5), SoundSettingsCodec.decodeEffects(text).settings)
    }

    @Test
    fun `the effects are off at first and kept over a restart`() {
        assertEquals(SoundSettingsCodec.NO_EFFECTS, store().effects())
        store().saveEffects(effects)
        assertEquals(effects, store().effects())
    }

    @Test
    fun `a backup brings its effects, and one from before the effects switches them off`() {
        val store = store()
        store.saveEffects(effects)
        val backup = store.exportJson()
        store.replaceAll("""{"version": 1, "outputs": []}""", OutputRules.phoneOutput)
        assertEquals(SoundSettingsCodec.NO_EFFECTS, store().effects())
        store.replaceAll(backup, OutputRules.phoneOutput)
        assertEquals(effects, store().effects())
    }

    @Test
    fun `effects that can't be read are off, and amounts stay in their range`() {
        assertEquals(SoundSettingsCodec.NO_EFFECTS, SoundSettingsCodec.decodeEffects("""{"effects": {"isOn": true, "room": "CAVE"}}"""))
        for (bad in listOf("\"loud\"", "null", "[]", "{}")) {
            val text = SoundSettingsCodec.encode(emptyList(), effects).replace("\"reverb\":35", "\"reverb\":$bad")
            assertEquals(bad, SoundSettingsCodec.NO_EFFECTS, SoundSettingsCodec.decodeEffects(text))
        }
        for (bad in listOf("NaN", "1e300", "-1e300", "-3")) {
            val text = SoundSettingsCodec.encode(emptyList(), effects).replace("\"reverb\":35", "\"reverb\":$bad")
            assertTrue(bad, SoundSettingsCodec.decodeEffects(text).reverb in 0L..100L)
        }
        val tooMuch = SoundSettingsCodec.encode(emptyList(), effects.copy(reverb = 900, stereoWidth = -900))
        val read = SoundSettingsCodec.decodeEffects(tooMuch)
        assertEquals(100L, read.reverb)
        assertEquals(-100L, read.stereoWidth)
    }

    @Test
    fun `settings that can't be saved change nothing`() {
        val store = store()
        store.onConnected(buds)
        val other = SoundSettingsStore(folder.newFolder().resolve("sound_settings.json")) { nowMs }
        other.onConnected(car)
        val before = store.exportJson()
        val file = folder.root.resolve("sound_settings.json")
        file.delete()
        file.resolve("in the way").mkdirs() // A folder of that name with something in it can't be replaced.
        assertThrows(IOException::class.java) { store.replaceAll(other.exportJson(), buds) }
        assertEquals(before, store.exportJson())
    }

    @Test
    fun `what a full phone did not save is kept, and the same effects again write it`() {
        val store = store()
        val file = folder.root.resolve("sound_settings.json")
        file.resolve("in the way").mkdirs()
        val effects = store.effects().copy(isOn = true, reverb = 40)
        val usb = SoundOutput("usb", "", SoundOutputKind.USB, false, DefaultOutputSounds.flat.copy(bassDb = 4.0))
        assertThrows(IOException::class.java) { store.save(usb) }
        assertThrows(IOException::class.java) { store.saveEffects(effects) }
        assertThrows("tried again", IOException::class.java) { store.saveEffects(effects) }
        assertEquals(listOf<Any>(usb.sound, effects), listOf(store.soundOf("usb"), store.effects()))

        file.deleteRecursively()
        store.saveEffects(effects)
        assertEquals(listOf<Any>(usb.sound, effects), listOf(store().soundOf("usb"), store().effects()))
        val written = file.lastModified().also { file.setLastModified(1_000) }
        assertTrue(written > 1_000)
        store.saveEffects(effects)
        assertEquals("nothing new, no write", 1_000, file.lastModified())
    }

    @Test
    fun `numbers of a made-up backup stay inside what the sliders can do`() {
        val wild = OutputSound(
            isEqOn = true, preset = "custom", bassDb = 1e300, trebleDb = -1e300, points = List(20_000) { EqPoint(-100.0, 60.0, -1.0) },
            isPreampAuto = false, preampDb = 200.0, autoEqId = null, autoEqFilters = emptyList(), isLevellingOn = true, targetLufs = 0.0,
            isSofteningOn = false,
        )
        val made = SoundSettingsCodec.encode(listOf(KnownOutput("usb", "", SoundOutputKind.USB, false, 1, wild)), SoundSettingsCodec.NO_EFFECTS)
        store().replaceAll(made, OutputRules.phoneOutput)
        val read = store().soundOf("usb")
        assertEquals(listOf(12.0, -12.0, 6.0, -8.0), listOf(read.bassDb, read.trebleDb, read.preampDb, read.targetLufs))
        assertEquals(List(32) { EqPoint(20.0, 12.0, 0.1) }, read.points)
    }

    @Test
    fun `a number that is none drops that output only and leaves nothing behind`() {
        val changed = DefaultOutputSounds.forOutput("usb").copy(bassDb = 3.0)
        val good = store().apply { save(SoundOutput("usb", "", SoundOutputKind.USB, false, changed)) }.exportJson()
        val bad = JSONObject(good).apply {
            getJSONArray("outputs").let { list -> (0 until list.length()).forEach { list.getJSONObject(it).getJSONObject("sound").put("bassDb", "NaN") } }
        }
        val store = store()
        store.replaceAll(bad.toString(), OutputRules.phoneOutput)
        assertEquals(DefaultOutputSounds.forOutput("usb"), store.soundOf("usb"))
        assertEquals(DefaultOutputSounds.forOutput("usb"), store().soundOf("usb"))
    }
}
