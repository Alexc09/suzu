package dev.musicplayer.music_player.widget

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import dev.musicplayer.music_player.extras.ColoursFromApp
import dev.musicplayer.music_player.extras.ExtrasColours
import dev.musicplayer.music_player.extras.SongColourStyle
import kotlin.math.PI
import kotlin.math.atan2
import kotlin.math.cbrt
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * The widget colours of a song as the app makes them, for the time when the app is closed: the hue
 * its cover is mostly made of (cover_hue.dart), and the theme's colours at that hue
 * (app_palette.dart, pastel_palettes.dart). The numbers here are the app's own; both sides are tested
 * against test/fixtures/widget_song_colours.json.
 */
object SongColours {
    /** The size of the cover that the app reads the hue from (coverHueArtworkPx in cover_hue_sync.dart). */
    const val COVER_PX = 144

    /** The app decodes it this wide. */
    private const val SAMPLE_WIDTH = 32

    /**
     * The hue (degrees, OKLCH) of the song's [cover], a JPEG; null when it has no colour. Without a
     * cover the one of the app's default cover.
     */
    fun hueOf(songId: Long, cover: ByteArray?): Double? {
        val pixels = cover?.let(::smallPixels) ?: return defaultCoverHue(songId)
        return dominantHue(pixels)
    }

    /** [cover] is small already, [COVER_PX] at most, so it is decoded whole. */
    private fun smallPixels(cover: ByteArray): IntArray? {
        val decoded = BitmapFactory.decodeByteArray(cover, 0, cover.size) ?: return null
        val height = maxOf(1, (decoded.height.toDouble() * SAMPLE_WIDTH / decoded.width).roundToInt())
        val small = Bitmap.createScaledBitmap(decoded, SAMPLE_WIDTH, height, true)
        return IntArray(SAMPLE_WIDTH * height).also { small.getPixels(it, 0, SAMPLE_WIDTH, 0, 0, SAMPLE_WIDTH, height) }
    }

    /** Below this chroma a pixel is grey. */
    private const val MIN_CHROMA = 0.04

    /** Each coloured pixel's hue counts as much as its chroma. A JPEG has no see-through pixels. */
    fun dominantHue(pixels: IntArray): Double? {
        var x = 0.0
        var y = 0.0
        for (pixel in pixels) {
            val (a, b) = oklabOf(pixel)
            val chroma = hypot(a, b)
            if (chroma < MIN_CHROMA) continue
            x += a
            y += b
        }
        if (x == 0.0 && y == 0.0) return null
        val degrees = atan2(y, x) * 180 / PI
        return if (degrees < 0) degrees + 360 else degrees
    }

    /** `defaultCoverHue` in song_cover.dart: FNV-1a over the digits of the song id. */
    fun defaultCoverHue(songId: Long): Double {
        var hash = 2166136261L
        for (digit in songId.toString()) hash = ((hash xor digit.code.toLong()) * 16777619L) and 0xFFFFFFFFL
        return 250.0 + (hash % 7 - 3) * 22
    }

    /** The light and the dark colours at [hue] in the theme that [app] says; its own without a hue. */
    fun at(hue: Double?, app: ColoursFromApp): Pair<ExtrasColours, ExtrasColours> = when {
        hue == null || app.songStyle == SongColourStyle.NONE -> app.ownLight to app.ownDark
        // A pastel theme is always light; its dark colours are the plain ones.
        app.songStyle == SongColourStyle.PASTEL -> app.ownLight.copy(
            primary = oklch(0.4, 0.12, hue).argb(),
            onPrimary = oklch(0.99, 0.005, hue).argb(),
        ) to dark(hue)
        app.songStyle == SongColourStyle.AMOLED -> light(hue) to amoled(hue)
        else -> light(hue) to dark(hue)
    }

    private fun light(hue: Double) = ExtrasColours(
        surfaceContainer = oklch(0.955, 0.018, hue).argb(),
        onSurface = oklch(0.22, 0.02, hue).argb(),
        onSurfaceVariant = oklch(0.45, 0.02, hue).argb(),
        primary = oklch(0.47, 0.13, hue).argb(),
        onPrimary = oklch(0.99, 0.005, hue).argb(),
        secondaryContainer = oklch(0.89, 0.045, hue).argb(),
        onSecondaryContainer = oklch(0.24, 0.05, hue).argb(),
        surfaceContainerHigh = oklch(0.93, 0.025, hue).argb(),
    )

    private fun darkPrimary(hue: Double) = oklch(0.82, 0.10, hue)

    private fun dark(hue: Double) = ExtrasColours(
        surfaceContainer = oklch(0.22, 0.018, hue).argb(),
        onSurface = oklch(0.93, 0.01, hue).argb(),
        onSurfaceVariant = oklch(0.72, 0.02, hue).argb(),
        primary = darkPrimary(hue).argb(),
        onPrimary = oklch(0.25, 0.06, hue).argb(),
        secondaryContainer = oklch(0.33, 0.05, hue).argb(),
        onSecondaryContainer = oklch(0.92, 0.03, hue).argb(),
        surfaceContainerHigh = oklch(0.26, 0.022, hue).argb(),
    )

    private fun amoled(hue: Double) = dark(hue).copy(
        surfaceContainer = darkPrimary(hue).mixedWithBlack(0.09).argb(),
        surfaceContainerHigh = darkPrimary(hue).mixedWithBlack(0.15).argb(),
    )

    /** Linear sRGB, each part 0 to 1. */
    private class LinearColour(red: Double, green: Double, blue: Double) {
        private val red = red.coerceIn(0.0, 1.0)
        private val green = green.coerceIn(0.0, 1.0)
        private val blue = blue.coerceIn(0.0, 1.0)

        /** `mixWithBlack` in oklch.dart. */
        fun mixedWithBlack(share: Double): LinearColour {
            val scale = share * share * share
            return LinearColour(red * scale, green * scale, blue * scale)
        }

        fun argb(): Int = (0xFF shl 24) or (encoded(red) shl 16) or (encoded(green) shl 8) or encoded(blue)

        private fun encoded(linear: Double): Int =
            ((if (linear <= 0.0031308) 12.92 * linear else 1.055 * linear.pow(1 / 2.4) - 0.055) * 255).roundToInt()
    }

    /** `oklch` in oklch.dart (OKLab by Björn Ottosson). */
    private fun oklch(lightness: Double, chroma: Double, hueDegrees: Double): LinearColour {
        val a = chroma * cos(hueDegrees * PI / 180)
        val b = chroma * sin(hueDegrees * PI / 180)
        val l = (lightness + 0.3963377774 * a + 0.2158037573 * b).pow(3)
        val m = (lightness - 0.1055613458 * a - 0.0638541728 * b).pow(3)
        val s = (lightness - 0.0894841775 * a - 1.2914855480 * b).pow(3)
        return LinearColour(
            4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
        )
    }

    /** The a and b of OKLab: chroma is their length and hue their angle. */
    private fun oklabOf(argb: Int): Pair<Double, Double> {
        val red = decoded(argb shr 16 and 0xFF)
        val green = decoded(argb shr 8 and 0xFF)
        val blue = decoded(argb and 0xFF)
        val l = cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue)
        val m = cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue)
        val s = cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue)
        return Pair(
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
        )
    }

    private fun decoded(channel: Int): Double {
        val encoded = channel / 255.0
        return if (encoded <= 0.04045) encoded / 12.92 else ((encoded + 0.055) / 1.055).pow(2.4)
    }
}
