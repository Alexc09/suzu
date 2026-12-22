package dev.musicplayer.music_player.playback

import android.content.Context
import android.net.Uri
import android.provider.MediaStore
import android.system.ErrnoException
import android.system.Os
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.TransferListener
import java.io.IOException

/**
 * How large and how old each song's file was when the player opened it. The player keeps the layout that
 * it read then: when another app writes another song over the file, that layout leads to a wrong place in
 * it or past its end, and the song fails although its file is whole ([hasChanged]).
 */
@OptIn(UnstableApi::class)
class SongFileStamps(private val context: Context) {
    private data class Stamp(val sizeBytes: Long, val modifiedSec: Long)

    /** By address. Only what the player has open or opened last is asked for. */
    private val stamps = object : LinkedHashMap<Uri, Stamp>() {
        override fun removeEldestEntry(eldest: Map.Entry<Uri, Stamp>) = size > KEPT
    }

    /** Media3's own way to read files, which also notes them. Media3 makes one source for each time it opens a song. */
    val dataSources = DataSource.Factory {
        DefaultDataSource.Factory(context).createDataSource().apply { addTransferListener(FirstOpening()) }
    }

    /** Whether there is another file at [address] than the player opened. False when there is none any more. */
    fun hasChanged(address: Uri): Boolean {
        val opened = synchronized(stamps) { stamps[address] } ?: return false
        val now = read(address) ?: return false
        return now != opened
    }

    private fun read(address: Uri): Stamp? = try {
        context.contentResolver.openFileDescriptor(address, "r")?.use {
            val file = Os.fstat(it.fileDescriptor)
            Stamp(file.st_size, file.st_mtime)
        }
    } catch (_: IOException) {
        null // Gone.
    } catch (_: SecurityException) {
        null // Not ours to read any more.
    } catch (_: ErrnoException) {
        null
    }

    /** Later openings of the same source read on in the old layout, also when the file is another one by then. */
    private inner class FirstOpening : TransferListener {
        private var isNoted = false

        override fun onTransferStart(source: DataSource, dataSpec: DataSpec, isNetwork: Boolean) {
            // Files opened from other apps can come from anywhere; asking for them again may take long.
            if (isNoted || dataSpec.uri.authority != MediaStore.AUTHORITY) return
            isNoted = true
            val stamp = read(dataSpec.uri) ?: return
            synchronized(stamps) {
                stamps.remove(dataSpec.uri)
                stamps[dataSpec.uri] = stamp
            }
        }

        override fun onTransferInitializing(source: DataSource, dataSpec: DataSpec, isNetwork: Boolean) = Unit

        override fun onBytesTransferred(source: DataSource, dataSpec: DataSpec, isNetwork: Boolean, bytesTransferred: Int) = Unit

        override fun onTransferEnd(source: DataSource, dataSpec: DataSpec, isNetwork: Boolean) = Unit
    }

    private companion object {
        /** Far more than the player has open at once. */
        const val KEPT = 50
    }
}
