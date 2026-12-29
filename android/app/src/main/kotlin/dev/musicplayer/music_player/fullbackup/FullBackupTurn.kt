package dev.musicplayer.music_player.fullbackup

import java.util.concurrent.atomic.AtomicReference

/** Lets one job of the process work at a time, be it a backup or a restore. */
class FullBackupTurn {
    private val holder = AtomicReference<Any?>(null)

    val isTaken: Boolean get() = holder.get() != null

    /** False while another job has the turn. */
    fun take(job: Any): Boolean = holder.compareAndSet(null, job)

    fun release(job: Any) {
        holder.compareAndSet(job, null)
    }
}
