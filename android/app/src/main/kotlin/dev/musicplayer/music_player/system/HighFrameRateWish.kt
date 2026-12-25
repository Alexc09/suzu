package dev.musicplayer.music_player.system

import android.os.Build
import android.os.Handler
import android.view.Surface
import androidx.annotation.RequiresApi

/**
 * Asks Android for the display's highest rate for the surface Flutter draws into. Flutter's engine
 * asks for none, so Android guesses the rate from the last frames. Only a hint, and only a switch
 * nobody sees: Android 11 cannot promise that, so there and before nothing is asked.
 *
 * Android keeps the rate up for as long as the wish stands, also when nothing moves. So it ends by
 * itself after [MAX_WISH_MS], should [end] never come.
 */
class HighFrameRateWish(
    private val sdk: Int,
    private val mainThread: Handler,
    private val highestRate: () -> Float?,
    private val surface: () -> Surface?,
) {
    private val endLate = Runnable { end() }

    fun start() {
        if (sdk < Build.VERSION_CODES.S) return
        // The highest one: with a lower wish Android would also leave out its own boost for a touch.
        val rate = highestRate() ?: return
        mainThread.removeCallbacks(endLate)
        mainThread.postDelayed(endLate, MAX_WISH_MS)
        ask(rate)
    }

    fun end() {
        if (sdk < Build.VERSION_CODES.S) return
        mainThread.removeCallbacks(endLate)
        ask(NO_WISH)
    }

    @RequiresApi(Build.VERSION_CODES.S)
    private fun ask(rate: Float) {
        // In the background there is none, and a new one starts without a wish.
        val current = surface()?.takeIf { it.isValid } ?: return
        current.setFrameRate(
            rate,
            Surface.FRAME_RATE_COMPATIBILITY_DEFAULT,
            Surface.CHANGE_FRAME_RATE_ONLY_IF_SEAMLESS,
        )
    }

    companion object {
        /** Longer than any page or sheet takes to slide. */
        const val MAX_WISH_MS = 2_000L
        private const val NO_WISH = 0f
    }
}
