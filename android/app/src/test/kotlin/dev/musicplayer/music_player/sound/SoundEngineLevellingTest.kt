package dev.musicplayer.music_player.sound

import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

@RunWith(RobolectricTestRunner::class)
class SoundEngineLevellingTest {
    @Test
    fun listenersHearTheSwitchAndTheTargetButNotTheEqualizer() {
        val engine = SoundEngine.inThisProcess(RuntimeEnvironment.getApplication())
        val before = engine.activeOutput()!!
        val on = before.copy(sound = before.sound.copy(isLevellingOn = true, targetLufs = -14.0))
        engine.setOutputSound(on)
        var changes = 0
        val listener: () -> Unit = { changes++ }
        engine.addLevellingListener(listener)
        try {
            engine.setOutputSound(on.copy(sound = on.sound.copy(bassDb = 3.0)))
            assertEquals(0, changes)
            engine.setOutputSound(on.copy(sound = on.sound.copy(targetLufs = -11.0)))
            assertEquals(1, changes)
            engine.setOutputSound(on.copy(sound = on.sound.copy(isLevellingOn = false, targetLufs = -11.0)))
            assertEquals(2, changes)
            engine.setOutputSound(on.copy(sound = on.sound.copy(isSofteningOn = true)))
            assertEquals(3, changes)
            engine.setOutputSound(on)
            assertEquals(4, changes)
            engine.setOutputSound(on.copy(sound = on.sound.copy(isLevellingOn = false, targetLufs = -11.0)))
            assertEquals(false, engine.activeOutput()!!.sound.isLevellingOn)
        } finally {
            engine.removeLevellingListener(listener)
            engine.setOutputSound(before)
        }
    }
}
