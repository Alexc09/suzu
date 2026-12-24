package dev.musicplayer.music_player.songfile

import android.content.Context
import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.playback.SpeedAndPitchStore
import dev.musicplayer.music_player.sound.EffectTargets
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundChainSpec
import dev.musicplayer.music_player.sound.SoundEngine

/** The sound a song is saved with: a snapshot, so what is changed in the player later does not reach the file. */
data class SongFileSound(
    val targets: EffectTargets,
    val playback: PlaybackParameters,
    /** The song's own tempo, which the delay and 8D follow; null when not known. */
    val bpm: Double?,
    /** The equalizer and its preamp. */
    val spec: SoundChainSpec = SoundChainSpec.UNCHANGED,
) {
    companion object {
        /**
         * The sound of these settings. [equalizer] is the output's sound whose equalizer goes into the file, or null for
         * none. Its levelling and softening stay out: they fit songs to each other while they play.
         */
        fun of(effects: SoundEffects, playback: PlaybackParameters, bpm: Double?, equalizer: OutputSound?) = SongFileSound(
            targets = EffectTargets.of(effects),
            playback = playback,
            bpm = bpm,
            spec = equalizer?.let { SoundChainSpec.of(it).copy(isLevellingOn = false, isSofteningOn = false) } ?: SoundChainSpec.UNCHANGED,
        )

        /** What the player would play the song [mediaStoreId] with at this moment, on the output in use. */
        fun playingNow(context: Context, mediaStoreId: Long, withEqualizer: Boolean): SongFileSound {
            val engine = SoundEngine.inThisProcess(context)
            return of(
                effects = engine.soundEffects(),
                playback = SpeedAndPitchStore.inThisProcess(context).parameters(),
                bpm = SongTempoStore.of(context).bpm(mediaStoreId),
                // An output that is not in the list yet plays with a flat equalizer: the same as none.
                equalizer = if (withEqualizer) engine.activeOutput()?.sound else null,
            )
        }
    }
}
