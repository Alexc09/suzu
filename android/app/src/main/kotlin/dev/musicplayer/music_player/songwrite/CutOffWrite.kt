package dev.musicplayer.music_player.songwrite

import java.io.InputStream

/**
 * Whether a file holds only the start of [whole], as a write that was cut off leaves it; an empty one too. Zeros may
 * follow the start: a file system leaves them where it had no time to write. Closes both.
 */
internal fun InputStream.holdsStartOf(whole: InputStream): Boolean =
    buffered().use { present ->
        whole.buffered().use { expected ->
            var isInZeros = false
            while (true) {
                val byte = present.read()
                if (byte < 0) break
                if (!isInZeros && byte == expected.read()) continue
                if (byte != 0) return false
                isInZeros = true
            }
        }
        true
    }
