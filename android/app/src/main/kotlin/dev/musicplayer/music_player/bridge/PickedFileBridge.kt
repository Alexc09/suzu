package dev.musicplayer.music_player.bridge

import android.net.Uri
import dev.musicplayer.music_player.system.PickedFileCopies
import dev.musicplayer.music_player.system.PickedFileUnreadableException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Hands Flutter the files the user picked in Android's file picker. */
class PickedFileBridge(private val copies: PickedFileCopies) : PickedFileHostApi {
    override suspend fun copyPickedFile(uri: String, maxBytes: Long): String? =
        try {
            withContext(Dispatchers.IO) { copies.copy(Uri.parse(uri), maxBytes) }?.path
        } catch (e: PickedFileUnreadableException) {
            throw BridgeError(UNREADABLE_CODE, e.message, null)
        }

    private companion object {
        const val UNREADABLE_CODE = "picked-file-unreadable"
    }
}
