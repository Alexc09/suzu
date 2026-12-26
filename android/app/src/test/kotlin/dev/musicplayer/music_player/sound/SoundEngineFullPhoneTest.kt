package dev.musicplayer.music_player.sound

import android.content.Context
import java.io.File
import java.io.IOException
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** What is changed on a full phone plays, the caller hears that it was not saved, and it is saved once there is room. */
@RunWith(RobolectricTestRunner::class)
class SoundEngineFullPhoneTest {
    private val context: Context = RuntimeEnvironment.getApplication()
    private val engine = SoundEngine.inThisProcess(context)
    private val outputBefore = engine.activeOutput()!!
    private val effectsBefore = engine.soundEffects()

    // The engine is one per process and keeps the folder of the test that made it.
    private val file: File = SoundEngine::class.java.getDeclaredField("store").run {
        isAccessible = true
        val store = get(engine)
        SoundSettingsStore::class.java.getDeclaredField("file").run {
            isAccessible = true
            get(store) as File
        }
    }

    private fun fill() {
        file.deleteRecursively()
        assertTrue(file.resolve("in the way").mkdirs())
    }

    private fun makeRoom() {
        file.parentFile!!.mkdirs()
        file.deleteRecursively()
    }

    private fun saved() = SoundSettingsStore(file) { 0 }

    @After
    fun putBack() {
        makeRoom()
        engine.setOutputSound(outputBefore)
        engine.setSoundEffects(effectsBefore)
        runBlocking { engine.awaitEffectsSaved() }
    }

    @Test
    fun anOutputsSoundPlaysThoughItIsNotSaved() {
        val on = outputBefore.copy(sound = outputBefore.sound.copy(isLevellingOn = true, targetLufs = -14.0))
        engine.setOutputSound(on)
        val louder = on.copy(sound = on.sound.copy(targetLufs = -11.0))
        var levellingChanges = 0
        val listener: () -> Unit = { levellingChanges++ }
        engine.addLevellingListener(listener)
        try {
            fill()
            assertThrows(IOException::class.java) { engine.setOutputSound(louder) }
            assertEquals("the player got it", 1, levellingChanges)
            assertEquals(louder.sound, engine.activeOutput()!!.sound)
            makeRoom()
            engine.setOutputSound(louder)
            assertEquals(louder.sound, saved().soundOf(louder.id))
        } finally {
            engine.removeLevellingListener(listener)
        }
    }

    @Test
    fun effectsPlayAndWhoeverWaitsHearsThatTheyAreNotSaved() = runBlocking {
        makeRoom()
        fill()
        val effects = effectsBefore.copy(isOn = true, reverb = 41)
        engine.setSoundEffects(effects)
        assertEquals(effects, engine.soundEffects())
        val answers = List(2) { async { runCatching { engine.awaitEffectsSaved() }.exceptionOrNull() } }.awaitAll()
        assertTrue(answers.toString(), answers.all { it is IOException })
        assertTrue("a backup still has them", engine.exportSettings().contains("41"))

        makeRoom()
        engine.setSoundEffects(effects)
        engine.awaitEffectsSaved()
        assertEquals(effects, saved().effects())
    }
}
