package dev.musicplayer.music_player.analysis

/** How many CPU threads a model may use on this phone. */
object ModelThreads {
    /** These cores stay free for the music and the screen. */
    private const val FREE_CORES = 2

    /**
     * [wanted], or fewer on a phone with few cores. More than 4 bring no speed, only heat: measured on a
     * phone with 8 cores, 2026-12-29.
     */
    fun of(wanted: Int, cores: Int = Runtime.getRuntime().availableProcessors()): Int =
        wanted.coerceAtMost(cores - FREE_CORES).coerceAtLeast(1)
}
