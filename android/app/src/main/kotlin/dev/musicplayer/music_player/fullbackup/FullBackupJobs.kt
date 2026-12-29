package dev.musicplayer.music_player.fullbackup

/** What to back up, and the limits that the finished zip is checked with. */
class FullBackupOrder(val request: FullBackupRequest, val limits: ZipDirectoryLimits)

/**
 * Makes full backups. [save] is that of [FullBackupSave], the clean-ups are those of [FullBackupCleanup]. If Android ends
 * the app's process during a backup, the next one says that it was cut off.
 */
class FullBackupJobs(
    note: FullBackupStateNote,
    schedule: (onFailure: (Throwable) -> Unit) -> Unit,
    private val save: (FullBackupOrder, isStopped: () -> Boolean, onProgress: (FullBackupStep) -> Unit) -> FullBackupEnd,
    private val cleanUp: () -> Unit,
    private val takeInterrupted: () -> String?,
    turn: FullBackupTurn = FullBackupTurn(),
    logFailure: (String, Throwable?) -> Unit = { _, _ -> },
) : OneAtATimeJobs<FullBackupOrder, FullBackupState>(note, schedule, turn, "full backup", logFailure) {
    override fun firstStateOf(order: FullBackupOrder) =
        FullBackupState.Running(order.request.treeUri, songsDone = 0, order.request.songs.count { !it.isMissing }, percent = 0, isWriting = false)

    override fun stopped(order: FullBackupOrder) = FullBackupState.Ended(order.request.treeUri, FullBackupEnd.Stopped)

    override fun failed(order: FullBackupOrder, reason: String) = FullBackupState.Ended(order.request.treeUri, FullBackupEnd.Failed(reason))

    override fun work(order: FullBackupOrder, signs: StopSigns, onStep: (FullBackupState) -> Unit): FullBackupState {
        val request = order.request
        // Made at the first step, which knows how many songs there are after all.
        var steps: FullBackupProgress? = null
        fun report(step: FullBackupStep) {
            val thinned = steps ?: FullBackupProgress(step.songCount, step.songBytes) { songsDone, percent ->
                onStep(FullBackupState.Running(request.treeUri, songsDone, step.songCount, percent, isWriting = true))
            }.also { steps = it }
            thinned.report(step.songsDone, step.copiedBytes)
        }
        val end = save(order, signs.isStopped, ::report)
        if (end is FullBackupEnd.Failed) logFailure("The full backup failed: ${end.reason}", null)
        // The user did not ask for it when only Android stopped the work.
        val isCutOff = end == FullBackupEnd.Stopped && !signs.isStoppedByUser()
        return FullBackupState.Ended(request.treeUri, if (isCutOff) FullBackupEnd.CutOff(fileName = null) else end)
    }

    /** Only the first step: after it a cut-off backup has a note of its own ([FullBackupNotes]). */
    override fun mustBeNoted(last: FullBackupState?, step: FullBackupState) = (last as? FullBackupState.Running)?.isWriting != true

    override fun letGo(order: FullBackupOrder, end: FullBackupState) {
        order.request.smallZip.delete()
    }

    override fun lookBack(isNews: Boolean): (FullBackupState?) -> FullBackupState? {
        val fileName = try {
            // With something else to tell, a cut-off backup keeps its note and is told at a later start.
            if (isNews) takeInterrupted() else null.also { cleanUp() }
        } catch (e: RuntimeException) {
            logFailure("Old full backups were not cleaned up", e)
            null
        }
        return { unended ->
            // Without a name it was cut off before it began to write. Once it writes, no name means that it got its own
            // name just before the end (it is in the folder), or that the folder can't be reached now: told later.
            val isCutOff = fileName != null || (unended as? FullBackupState.Running)?.isWriting == false
            if (isCutOff) FullBackupState.Ended(unended?.treeUri, FullBackupEnd.CutOff(fileName)) else null
        }
    }
}
