package dev.musicplayer.music_player.tageditor

/**
 * Saves the comments of an MP3 so that each save keeps exactly those it was given. Left alone, TagLib
 * adds one at every save when the comments are not in the usual frame (COMM): it puts several
 * comments together in a text frame (TXXX), finds no COMM, and makes one from the first comment for the
 * old ID3v1 tag. The Android library has no switch for that.
 *
 * So one comment always gets a COMM of its own, which is all TagLib looks for. A comment that a file
 * already has twice stays twice: nobody can tell whether that was on purpose.
 */
object Id3Comments {
    private const val COMMENTS = "COMMENT"

    /** TagLib writes this key as a COMM with the description "COMMENT", and reads it back as [COMMENTS]. */
    private const val COMMENT_IN_ITS_OWN_FRAME = "COMMENT:COMMENT"

    /**
     * Saves [properties] with [write], which replaces the file's whole tag. [readComments] gives the
     * comments the file has now. False when a write failed: the file may then lack its comments.
     */
    fun save(
        properties: Map<String, List<String>>,
        write: (Map<String, List<String>>) -> Boolean,
        readComments: () -> List<String>,
    ): Boolean {
        // An empty comment would make TagLib remove the others.
        val comments = properties[COMMENTS].orEmpty().filter(String::isNotBlank)
        if (comments.isEmpty() || COMMENT_IN_ITS_OWN_FRAME in properties) return write(properties)
        if (comments.size > 1) {
            // The last one, because TagLib reads this key after the other: the order stays.
            return write(
                properties + mapOf(COMMENTS to comments.dropLast(1), COMMENT_IN_ITS_OWN_FRAME to comments.takeLast(1)),
            )
        }
        val withOneComment = properties + (COMMENTS to comments)
        if (!write(withOneComment)) return false
        if (readComments().count(String::isNotBlank) <= 1) return true
        // It was in a text frame, as ffmpeg writes it, and TagLib left it there. Without that frame it gets a COMM.
        return write(properties - COMMENTS) && write(withOneComment)
    }
}
