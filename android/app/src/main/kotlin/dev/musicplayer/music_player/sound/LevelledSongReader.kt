package dev.musicplayer.music_player.sound

import android.util.Log
import dev.musicplayer.music_player.analysis.job.LoudnessFailure
import dev.musicplayer.music_player.bridge.LevelledSong
import dev.musicplayer.music_player.bridge.LoudnessOrigin
import dev.musicplayer.music_player.bridge.SoundOutput
import kotlin.math.abs
import kotlinx.coroutines.CancellationException

/**
 * Answers Song info: how loud a song is and what levelling does to it on the output in use, playing
 * or not. It uses the player's own rules ([SongLoudnessLookup], [SoundChainSpec], [SongLevelling]),
 * so the screen can't say something else than what levelling does.
 *
 * [loudnessInPlayer] is the loudness the player levels the song by now, null when the song is not in
 * the player. The player looks a song's loudness up when the song starts, so a song measured while
 * it plays keeps its old gain until it starts again.
 *
 * [loudnessFailure] says why the analysis job has no loudness of a song it was done with.
 */
class LevelledSongReader(
    private val replayGain: ReplayGainReader,
    private val store: SongLoudnessStore,
    private val activeOutput: () -> SoundOutput?,
    private val loudnessInPlayer: (songId: Long) -> SongLoudness?,
    private val loudnessFailure: (mediaStoreId: Long) -> LoudnessFailure?,
) {
    /** Null when the file can't be read, or a new output's settings are not made yet. */
    suspend fun read(songId: Long, mediaStoreId: Long): LevelledSong? {
        val tagGainDb = try {
            replayGain.trackGainDb(mediaStoreId)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.i(TAG, "Could not read the tags: ${e.javaClass.simpleName}")
            return null
        }
        val loudness = SongLoudnessLookup({ mediaStoreId }, store).loudnessOf(songId, tagGainDb)
        val output = activeOutput() ?: return null
        val spec = SoundChainSpec.of(output.sound)
        val gainDb = spec.levellingGainDb(loudness)
        return LevelledSong(
            loudnessLufs = loudness.lufs,
            origin = when (loudness.source) {
                LoudnessSource.TAG -> LoudnessOrigin.TAG
                LoudnessSource.MEASURED -> LoudnessOrigin.MEASURED
                LoudnessSource.ASSUMED -> when (loudnessFailure(mediaStoreId)) {
                    LoudnessFailure.NOT_MEASURABLE -> LoudnessOrigin.SILENT_OR_TOO_SHORT
                    LoudnessFailure.SONG_FAILED -> LoudnessOrigin.ANALYSIS_FAILED
                    null -> LoudnessOrigin.NOT_MEASURED_YET
                }
            },
            isLevellingOn = spec.isLevellingOn,
            targetLufs = spec.targetLufs,
            gainDb = gainDb,
            missingDb = SongLevelling.missingDb(spec.isLevellingOn, spec.targetLufs, loudness),
            isFromNextStart = loudnessInPlayer(songId)
                ?.let { abs(spec.levellingGainDb(it) - gainDb) >= SMALLEST_SHOWN_DB } ?: false,
            outputKind = output.kind,
            outputName = output.name,
        )
    }

    private fun SoundChainSpec.levellingGainDb(loudness: SongLoudness) =
        SongLevelling.gainDb(isLevellingOn, targetLufs, loudness)

    private companion object {
        const val TAG = "LevelledSongReader"

        /** Song info shows one decimal, so it counts a smaller change as none. */
        const val SMALLEST_SHOWN_DB = 0.05
    }
}
