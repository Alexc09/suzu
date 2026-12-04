package dev.musicplayer.music_player.system

/** Thrown when a file name has nothing usable left after [ExportFileNames.sanitise], or two names collide. */
class InvalidFileNameException(message: String) : IllegalArgumentException(message)

/**
 * Makes file names safe to write through the Storage Access Framework and into the share cache.
 * Phone storage and SD cards use FAT-style name rules, and the provider quietly changes a name it
 * does not accept. Changing it here first means the name we look up (to overwrite an earlier
 * export) is the name the provider really writes.
 */
object ExportFileNames {
    private const val REPLACEMENT = '_'
    private const val NOT_ALLOWED = "\"*/:<>?\\|"
    private const val FIRST_PRINTABLE = ' '
    private const val DELETE_CHAR = '\u007F'

    /** Linux and FAT both cap a name at 255 bytes. */
    const val MAX_NAME_BYTES = 255

    /**
     * Characters Android does not allow become `_`; spaces at both ends and dots at the end are
     * dropped. Throws [InvalidFileNameException] when nothing usable is left ("", ".", "..").
     * A name over [MAX_NAME_BYTES] bytes of UTF-8 is shortened before its extension.
     */
    fun sanitise(fileName: String): String {
        val replaced = fileName.map { if (isAllowed(it)) it else REPLACEMENT }.joinToString("")
        val trimmed = replaced.trim().trimEnd('.')
        if (trimmed.isEmpty() || trimmed.all { it == '.' }) {
            throw InvalidFileNameException("\"$fileName\" is not a usable file name")
        }
        return shortened(trimmed)
    }

    /**
     * Sanitises every name and checks no two end up the same, because the second would overwrite
     * the first. Checks them all before anything is written.
     */
    fun sanitiseAll(fileNames: List<String>): List<String> {
        val sanitised = fileNames.map(::sanitise)
        val duplicates = sanitised.groupBy { it }.filterValues { it.size > 1 }.keys
        if (duplicates.isNotEmpty()) {
            throw InvalidFileNameException("More than one file would be named ${duplicates.joinToString()}")
        }
        return sanitised
    }

    private fun isAllowed(char: Char): Boolean =
        char >= FIRST_PRINTABLE && char != DELETE_CHAR && char !in NOT_ALLOWED

    private fun shortened(fileName: String): String {
        if (byteLength(fileName) <= MAX_NAME_BYTES) return fileName
        val dot = fileName.lastIndexOf('.')
        val extension = if (dot > 0) fileName.substring(dot) else ""
        var base = fileName.substring(0, fileName.length - extension.length)
        while (base.isNotEmpty() && byteLength(base + extension) > MAX_NAME_BYTES) {
            base = base.dropLast(1)
            // Never cut a surrogate pair in half.
            if (base.isNotEmpty() && base.last().isHighSurrogate()) base = base.dropLast(1)
        }
        if (base.isEmpty()) throw InvalidFileNameException("\"$fileName\" is too long to shorten")
        return base + extension
    }

    private fun byteLength(text: String): Int = text.toByteArray(Charsets.UTF_8).size
}
