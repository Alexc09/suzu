package dev.musicplayer.music_player.widget

import dev.musicplayer.music_player.car.CarSong
import dev.musicplayer.music_player.extras.QueueReplacements

/**
 * The widgets' "Shuffle all": every song the app last listed, in plain random order, like the
 * car's Library › Shuffle all. [replaceQueue] puts the songs in the player; the app is told
 * after it, so it can show the new list ([QueueReplacements]).
 */
object WidgetShuffleAll {
    /** False when there are no songs (nothing changed). */
    fun start(
        songs: List<CarSong>,
        replaceQueue: (List<CarSong>) -> Unit,
        replacements: QueueReplacements = QueueReplacements.inThisProcess,
    ): Boolean {
        if (songs.isEmpty()) return false
        val shuffled = songs.shuffled()
        replaceQueue(shuffled)
        replacements.report(shuffled.map { it.id }, QueueReplacements.WIDGET_SHUFFLE_ALL)
        return true
    }
}
