package dev.musicplayer.music_player.playback

import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.language.AppWords

/**
 * The app's own words inside queue items: "Unknown artist", and "Opened file" for a hidden title. They are written
 * when an item is made, so after a change of language the songs already in the queue need the new ones.
 */
class QueueWords(private val words: AppWords) {
    private var shown = Shown(words)

    private class Shown(words: AppWords) {
        val unknownArtist = words.text(R.string.unknown_artist)
        val hiddenTitle = words.text(R.string.opened_file_hidden_title)
    }

    /** One Media3 call for the whole range, as `QueueFacts`: the files stay the same, so the current song plays on. */
    fun refresh(player: Player) {
        val before = shown
        shown = Shown(words)
        val queue = (0 until player.mediaItemCount).map(player::getMediaItemAt)
        val renewed = queue.map { renew(it, before) }
        val from = queue.indices.firstOrNull { renewed[it] !== queue[it] } ?: return
        val to = queue.indices.last { renewed[it] !== queue[it] } + 1
        player.replaceMediaItems(from, to, renewed.subList(from, to))
    }

    private fun renew(item: MediaItem, before: Shown): MediaItem {
        val facts = item.mediaMetadata
        val hasOldArtist = facts.artist?.toString() == before.unknownArtist && before.unknownArtist != shown.unknownArtist
        // Also a library song, when another app opened its file.
        val isHidden = item.localConfiguration?.tag is OwnSongDetails
        val hasOldTitle = isHidden && facts.title?.toString() == before.hiddenTitle && before.hiddenTitle != shown.hiddenTitle
        if (!hasOldArtist && !hasOldTitle) return item
        val newFacts = facts.buildUpon()
        if (hasOldArtist) newFacts.setArtist(shown.unknownArtist)
        if (hasOldTitle) newFacts.setTitle(shown.hiddenTitle).setDisplayTitle(shown.hiddenTitle)
        return item.buildUpon().setMediaMetadata(newFacts.build()).build()
    }
}
