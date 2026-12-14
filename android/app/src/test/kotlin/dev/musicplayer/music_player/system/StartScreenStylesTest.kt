package dev.musicplayer.music_player.system

import android.content.res.Resources
import dev.musicplayer.music_player.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class StartScreenStylesTest {
    @Test
    fun eachAppThemeHasItsOwnStartScreen() {
        val expected = mapOf(
            "light" to R.style.StartScreen_Light,
            "dark" to R.style.StartScreen_Dark,
            "amoledBlack" to R.style.StartScreen_Black,
            "candy" to R.style.StartScreen_Candy,
            "sky" to R.style.StartScreen_Sky,
            "cloud" to R.style.StartScreen_Cloud,
            "fox" to R.style.StartScreen_Fox,
        )
        expected.forEach { (theme, style) -> assertEquals(theme, style, StartScreenStyles.forAppTheme(theme)) }
        assertEquals(expected.size, expected.values.toSet().size)
    }

    @Test
    fun followTheSystemUsesTheManifestStartScreen() {
        assertEquals(Resources.ID_NULL, StartScreenStyles.forAppTheme("system"))
    }

    @Test
    fun anUnknownThemeIsAnError() {
        assertThrows(IllegalArgumentException::class.java) { StartScreenStyles.forAppTheme("purple") }
    }
}
