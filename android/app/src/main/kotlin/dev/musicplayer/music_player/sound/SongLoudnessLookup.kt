package dev.musicplayer.music_player.sound

/**
 * A song's loudness for levelling: its ReplayGain tag when it has one, else the phone's
 * measurement, else the assumed loudness ([SongLevelling.loudnessOf]).
 *
 * [mediaStoreIdOf] turns our song id into its MediaStore id (KnownSongs), which is the key of the
 * measurements in [store].
 */
class SongLoudnessLookup(
    private val mediaStoreIdOf: (songId: Long) -> Long?,
    private val store: SongLoudnessStore,
) {
    fun loudnessOf(songId: Long, tagGainDb: Double?): SongLoudness {
        val measuredLufs = if (tagGainDb == null) mediaStoreIdOf(songId)?.let(store::measuredLufs) else null
        return SongLevelling.loudnessOf(tagGainDb, measuredLufs)
    }
}
