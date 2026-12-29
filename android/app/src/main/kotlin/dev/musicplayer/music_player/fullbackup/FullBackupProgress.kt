package dev.musicplayer.music_player.fullbackup

/**
 * Thins out the progress of [FullBackupSave], which comes after every buffer: [onStep] is called at most
 * [MAX_STEPS] + 1 times, the first time at once.
 */
class FullBackupProgress(
    private val songCount: Int,
    private val songBytes: Long,
    private val onStep: (songsDone: Int, percent: Int) -> Unit,
) {
    private var last = -1

    fun report(songsDone: Int, copiedBytes: Long) {
        // The sizes come from the library, so they can be too small or not known.
        val step = when {
            songBytes > 0 -> copiedBytes.coerceAtMost(songBytes) * MAX_STEPS / songBytes
            songCount > 0 -> songsDone.toLong() * MAX_STEPS / songCount
            else -> 0
        }.toInt()
        if (step <= last) return
        last = step
        onStep(songsDone, step * WHOLE_PERCENT / MAX_STEPS)
    }

    companion object {
        /** With the start and the end this stays below the 200 messages that Flutter gets for one backup. */
        const val MAX_STEPS = 150
        private const val WHOLE_PERCENT = 100
    }
}
