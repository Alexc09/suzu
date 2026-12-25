package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.system.HighFrameRateWish

/** Lets Flutter ask for the display's high rate while a page slides. */
class FrameRateBridge(private val wish: HighFrameRateWish) : FrameRateHostApi {
    override fun wishHighRate() = wish.start()

    override fun giveRateBack() = wish.end()
}
