package dev.musicplayer.music_player.fullbackup

/**
 * Which paths in a backup are safe to use below a folder. A bad path is refused, never cleaned: a
 * cleaned one could turn into the path of another file.
 *
 * Wanted: [maxPartBytes] 255 (what Android's storage allows for one name) and [maxParts] 32.
 */
data class ZipNameRules(val maxPartBytes: Int, val maxParts: Int) {
    /** For a path with `/` between its parts, such as `music/Music/Pop/one.mp3`. */
    fun isSafePath(path: String): Boolean {
        val parts = path.split(SEPARATOR)
        return parts.size <= maxParts && parts.all(::isSafePart)
    }

    /** For the name of one file or folder. */
    fun isSafePart(part: String): Boolean =
        part.isNotEmpty() && part != "." && part != ".." &&
            part.indices.all { isSafeCharacter(part, it) } &&
            part.toByteArray(Charsets.UTF_8).size <= maxPartBytes

    companion object {
        const val SEPARATOR = '/'

        /** Half of a surrogate pair is no character, and turns into another one when it is written. */
        internal fun isSafeCharacter(text: String, index: Int): Boolean {
            val character = text[index]
            return when {
                character == SEPARATOR || character == '\\' || character.isISOControl() -> false
                character.isHighSurrogate() -> text.getOrNull(index + 1)?.isLowSurrogate() == true
                character.isLowSurrogate() -> text.getOrNull(index - 1)?.isHighSurrogate() == true
                else -> true
            }
        }
    }
}
