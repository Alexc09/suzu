package dev.musicplayer.music_player.analysis

/**
 * Reads the reference arrays in src/test/resources/analysis/. They were made from synthetic signals
 * (sines and a chirp, no real music) by music-lora's research/on-phone-tagging/frontend.py, the
 * front-end that matches Essentia; one row per line, values separated by spaces.
 */
object ReferenceArrays {
    fun rows(name: String): List<FloatArray> {
        val stream = checkNotNull(javaClass.classLoader?.getResourceAsStream("analysis/$name")) { "Missing resource $name" }
        return stream.bufferedReader().readLines().filter { it.isNotBlank() }.map { line ->
            line.trim().split(' ').map { it.toFloat() }.toFloatArray()
        }
    }

    fun row(name: String): FloatArray = rows(name).single()
}
