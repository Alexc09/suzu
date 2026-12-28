package dev.musicplayer.music_player.sound

/** How the sound turns into the levels of the bars on Suzu's desk ([SoundLevelTap]). */
object SoundLevelsConfig {
    /** From low to high, each as wide as the others to the ear, over [LOWEST_HZ] to [HIGHEST_HZ]. */
    const val BAND_COUNT = 12
    const val LOWEST_HZ = 50.0
    const val HIGHEST_HZ = 14_000.0

    const val VALUES_PER_SECOND = 20

    /** A band this loud or softer is 0, at [FULL_DB] or louder it is 1. A tone at full scale has 0 dB. */
    const val EMPTY_DB = -55.0
    const val FULL_DB = -12.0

    /** Music gets softer towards the high notes: they are lifted by this much, the low ones lowered. */
    const val TILT_DB_PER_OCTAVE = 2.0
    const val TILT_MIDDLE_HZ = 1000.0

    /** The way from here to a painted frame takes about this long. */
    const val DELIVERY_MS = 20L
}
