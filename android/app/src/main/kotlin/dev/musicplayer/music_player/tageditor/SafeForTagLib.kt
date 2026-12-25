package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import java.io.FileInputStream
import java.io.IOException
import java.nio.channels.FileChannel

/**
 * Whether TagLib can open a file without ending the app. It follows parts inside parts by calling itself with no
 * limit (repaired in TagLib 2.3.2, which no Android library has yet), so a small made-up file fills its stack.
 */
object SafeForTagLib {
    /** Leaves the place that [song] is read from as it is. False also when it can't be read. */
    fun check(song: ParcelFileDescriptor): Boolean = try {
        // Not closed: that would close [song].
        check(FileInputStream(song.fileDescriptor).channel)
    } catch (e: IOException) {
        false
    }

    /** Whatever the file calls itself: TagLib goes by its name, its first bytes, or both. */
    fun check(file: FileChannel): Boolean = Mp4Nesting.isSafe(file) && Id3Nesting.isSafe(file)
}
