package dev.musicplayer.music_player.widget

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.extras.ColoursFromApp
import dev.musicplayer.music_player.extras.ExtrasColours
import dev.musicplayer.music_player.extras.ExtrasThemeMode
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.SongColourStyle
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.GraphicsMode
import java.io.File

/** The widgets' colours of a song that the app has not sent any for. */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class SongColoursTest {
    /** Written from the app's own colours by test/app/widget_song_colours_test.dart. */
    private val ofTheApp = JSONObject(File("../../test/fixtures/widget_song_colours.json").readText())

    @Test
    fun everyThemeHasTheAppsColoursAtEveryHue() {
        val themes = ofTheApp.getJSONArray("themes").objects()
        assertEquals(8, themes.size)
        for (theme in themes) {
            val sent = sentBy(theme)
            for (song in theme.getJSONArray("songs").objects()) {
                val (light, dark) = SongColours.at(song.getDouble("hue"), sent)
                val name = "${theme.getString("theme")} at ${song.getDouble("hue")}"
                assertEquals("$name, light", coloursOf(song.getJSONArray("light")), light)
                assertEquals("$name, dark", coloursOf(song.getJSONArray("dark")), dark)
            }
            assertEquals(sent.ownLight to sent.ownDark, SongColours.at(null, sent))
        }
    }

    @Test
    fun aCoverHasTheHueThatTheAppFinds() {
        for (cover in ofTheApp.getJSONArray("covers").objects()) {
            val pixels = cover.getJSONArray("pixels").let { rows ->
                IntArray(rows.length()) { i ->
                    val rgb = rows.getJSONArray(i)
                    (0xFF shl 24) or (rgb.getInt(0) shl 16) or (rgb.getInt(1) shl 8) or rgb.getInt(2)
                }
            }
            val hue = SongColours.dominantHue(pixels)
            if (cover.isNull("hue")) assertNull(hue) else assertEquals(cover.getDouble("hue"), hue!!, 1e-6)
        }
        for (song in ofTheApp.getJSONArray("defaultCovers").objects()) {
            assertEquals(song.getDouble("hue"), SongColours.hueOf(song.getLong("songId"), cover = null)!!, 0.0)
        }
    }

    /** Android and Flutter make a picture small in their own ways: a hue this near looks the same. */
    @Test
    fun aPictureHasTheHueThatTheAppFinds() {
        val picture = File("../../test/fixtures/made_up_cover.jpg").readBytes()
        assertEquals(ofTheApp.getDouble("pictureHue"), SongColours.hueOf(1, picture)!!, 1.5)
    }

    @Test
    fun aSongTheAppDidNotSendNeverHasTheLastSongsColours() {
        val sent = sentBy(ofTheApp.getJSONArray("themes").objects().first { it.getString("theme") == "light" })
        val widgets = widgets(NowPlayingExtras().apply { updateColours(sent) })

        assertEquals(WidgetColours(sent.light, sent.light), widgets.coloursFor(song(7)))
        val expected = SongColours.at(SongColours.defaultCoverHue(8), sent).first
        assertEquals(WidgetColours(expected, expected), widgets.coloursFor(song(8)))
        assertNotEquals(sent.light, expected)
        assertEquals("a third one", SongColours.at(SongColours.defaultCoverHue(9), sent).first, widgets.coloursFor(song(9)).day)
        assertEquals("no song", sent.ownLight, widgets.coloursFor(PlayerWidgetState.NothingPlayed(3)).day)
    }

    @Test
    fun withTheSwitchOffEverySongHasTheThemesColours() {
        val sent = sentBy(ofTheApp.getJSONArray("themes").objects().first())
            .copy(songId = null, songStyle = SongColourStyle.NONE)
        val widgets = widgets(NowPlayingExtras().apply { updateColours(sent) })
        assertEquals(WidgetColours(sent.ownLight, sent.ownLight), widgets.coloursFor(song(8)))
    }

    @Test
    fun aNewProcessMakesTheColoursFromWhatWasSaved() {
        val sent = sentBy(ofTheApp.getJSONArray("themes").objects().first { it.getString("theme") == "candy" })
        store.save(sent)
        assertEquals(sent, store.load())
        val expected = SongColours.at(SongColours.defaultCoverHue(8), sent).first
        assertEquals(expected, widgets(NowPlayingExtras()).coloursFor(song(8)).day)
        assertTrue(expected.surfaceContainer == sent.ownLight.surfaceContainer)
    }

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val store = ExtrasColourStore(context.getSharedPreferences("test_song_colours", Context.MODE_PRIVATE))

    private fun widgets(extras: NowPlayingExtras) =
        PlayerWidgetUpdater(context, extras, store, library = { CarLibrary.NOTHING_FROM_APP })

    private fun song(id: Long) = PlayerWidgetState.Song(
        id, mediaStoreId = null, "Paper Lanterns", "Made-up Band",
        isPlaying = true, progress = 0, isFavourite = false, canLike = false,
    )

    /** What the app sends in [theme] while song 7 plays, whose hue is the second in the file. */
    private fun sentBy(theme: JSONObject): ColoursFromApp {
        val song = theme.getJSONArray("songs").getJSONObject(1)
        return ColoursFromApp(
            light = coloursOf(song.getJSONArray("light")),
            dark = coloursOf(song.getJSONArray("dark")),
            themeMode = ExtrasThemeMode.LIGHT,
            songId = 7,
            songStyle = SongColourStyle.valueOf(theme.getString("songStyle")),
            ownLight = coloursOf(theme.getJSONArray("ownLight")),
            ownDark = coloursOf(theme.getJSONArray("ownDark")),
        )
    }

    private fun coloursOf(argb: JSONArray): ExtrasColours {
        val v = List(argb.length()) { argb.getLong(it).toInt() }
        assertEquals(8, v.size)
        return ExtrasColours(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7])
    }

    private fun JSONArray.objects() = List(length()) { getJSONObject(it) }
}
