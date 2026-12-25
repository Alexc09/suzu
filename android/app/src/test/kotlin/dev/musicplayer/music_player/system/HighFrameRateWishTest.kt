package dev.musicplayer.music_player.system

import android.graphics.SurfaceTexture
import android.os.Handler
import android.os.Looper
import android.view.Surface
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.shadows.ShadowSurface

/** What Flutter's surface is asked for while a page slides, and that the wish always ends. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [RecordingSurface::class])
class HighFrameRateWishTest {
    private var surface: Surface? = Surface(SurfaceTexture(0))

    @Before
    fun forgetEarlierWishes() = RecordingSurface.wishes.clear()

    private fun wish(sdk: Int = 34, highestRate: Float? = 120f) =
        HighFrameRateWish(sdk, Handler(Looper.getMainLooper()), { highestRate }, { surface })

    private fun waitFor(ms: Long) = shadowOf(Looper.getMainLooper()).idleFor(ms, TimeUnit.MILLISECONDS)

    @Test
    fun `asks for the highest rate without a visible switch and gives it back`() {
        val wish = wish()
        wish.start()
        assertEquals(listOf(HIGH), RecordingSurface.wishes)
        wish.end()
        assertEquals(listOf(HIGH, NONE), RecordingSurface.wishes)
        waitFor(HighFrameRateWish.MAX_WISH_MS)
        assertEquals(listOf(HIGH, NONE), RecordingSurface.wishes)
    }

    @Test
    fun `a wish nobody gives back ends by itself`() {
        wish().start()
        waitFor(HighFrameRateWish.MAX_WISH_MS)
        assertEquals(listOf(HIGH, NONE), RecordingSurface.wishes)
    }

    @Test
    fun `a second slide gets the whole time`() {
        val wish = wish()
        wish.start()
        waitFor(HighFrameRateWish.MAX_WISH_MS - 1)
        wish.start()
        waitFor(HighFrameRateWish.MAX_WISH_MS - 1)
        assertEquals(listOf(HIGH, HIGH), RecordingSurface.wishes)
        waitFor(1)
        assertEquals(listOf(HIGH, HIGH, NONE), RecordingSurface.wishes)
    }

    @Test
    fun `Android 11 is asked for nothing`() {
        val wish = wish(sdk = 30)
        wish.start()
        wish.end()
        waitFor(HighFrameRateWish.MAX_WISH_MS)
        assertEquals(emptyList<Wish>(), RecordingSurface.wishes)
    }

    @Test
    fun `without a surface, a usable one or a display nothing is asked`() {
        wish(highestRate = null).start()
        surface?.release()
        wish().start()
        surface = null
        wish().start()
        waitFor(HighFrameRateWish.MAX_WISH_MS)
        assertEquals(emptyList<Wish>(), RecordingSurface.wishes)
    }

    private companion object {
        val HIGH = Wish(120f, Surface.FRAME_RATE_COMPATIBILITY_DEFAULT, Surface.CHANGE_FRAME_RATE_ONLY_IF_SEAMLESS)
        val NONE = Wish(0f, Surface.FRAME_RATE_COMPATIBILITY_DEFAULT, Surface.CHANGE_FRAME_RATE_ONLY_IF_SEAMLESS)
    }
}

data class Wish(val rate: Float, val compatibility: Int, val strategy: Int)

@Implements(Surface::class)
class RecordingSurface : ShadowSurface() {
    @Implementation(minSdk = 31)
    fun setFrameRate(rate: Float, compatibility: Int, strategy: Int) {
        wishes += Wish(rate, compatibility, strategy)
    }

    companion object {
        val wishes = mutableListOf<Wish>()
    }
}
