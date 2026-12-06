package dev.musicplayer.music_player.bridge

/** The wallpaper's accent colour for Settings › Look › Colour source "Material You". */
object WallpaperAccent {
    /** Android 12 (API 31) is the first with dynamic colour. */
    const val FIRST_SDK = 31

    /**
     * [readColour] (ARGB int, only called on Android 12+) as an unsigned number for Flutter, or
     * null when the phone is older.
     */
    fun of(sdkInt: Int, readColour: () -> Int): Long? =
        if (sdkInt < FIRST_SDK) null else readColour().toLong() and 0xFFFFFFFFL
}
