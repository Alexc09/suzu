package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.util.concurrent.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** [title] names the song in the notification. */
data class ChordRequest(val songId: Long, val uri: String, val model: ChordModel, val title: String = "")

/** Where one song's chords with one model stand. */
enum class ChordJobState {
    /** Worked on now. */
    RUNNING,

    /** Begun, then set aside (a Fast song went first, or Android stopped the work): goes on from [ChordJobStatus.percent]. */
    PAUSED,

    /** Not begun yet. */
    WAITING,
}

/** One song and model that the user asked chords for: [percent] is 0..100, rounded down. */
data class ChordJobStatus(val songId: Long, val title: String, val model: ChordModel, val state: ChordJobState, val percent: Int)

/**
 * The chords at work: [jobs] not yet done, in the order they run (the one at work first), and how many of this run
 * are [done] (finished or failed). A run lasts while [jobs] is not empty; then [done] starts again at 0.
 */
data class ChordRun(val jobs: List<ChordJobStatus>, val done: Int) {
    companion object {
        val NONE = ChordRun(emptyList(), 0)
    }
}
/** Why a song has no chords. */
enum class ChordFailure { MODEL_MISSING, UNREADABLE_SONG, NOT_ENOUGH_MEMORY, OTHER }

sealed interface ChordEvent {
    val request: ChordRequest

    /** [done] is 0..1. */
    data class Progress(override val request: ChordRequest, val done: Double) : ChordEvent
    data class Finished(override val request: ChordRequest, val chords: SongChords) : ChordEvent
    data class Failed(override val request: ChordRequest, val failure: ChordFailure) : ChordEvent
}

/**
 * The songs whose chords the user asked for: one at a time, in the order asked, but Fast (seconds) before Detailed
 * (minutes): a detailed song that is running pauses for it and then goes on. They live only in memory; if Android
 * ends the app they are gone and the user's next press starts again.
 *
 * [schedule] makes someone call [runAll] on a background thread ([ChordWorker]). Thread-safe.
 */
class ChordJobs(
    private val schedule: () -> Unit,
    private val analyse: (ChordRequest, UnfinishedSong, onProgress: (Double) -> Unit, isCancelled: () -> Boolean) -> SongChords,
    private val logFailure: (ChordRequest, Throwable) -> Unit = { _, _ -> },
) {
    private class Job(val request: ChordRequest) {
        @Volatile var isCancelled = false
        @Volatile var lastPercent = -1

        /** Taken from the line at least once: if it waits again, it is paused. */
        @Volatile var hasRun = false

        /** Goes away with the job, so a cancelled or finished song keeps no memory. */
        val unfinished = UnfinishedSong()
    }

    private val lock = Any()
    private val waiting = ArrayDeque<Job>()
    private var running: Job? = null
    @Volatile private var isFastWaiting = false

    /** Finished while no screen was listening; given to the next one that asks for the same song and model. */
    private var unheard: ChordEvent.Finished? = null
    private val mutableIsBusy = MutableStateFlow(false)

    /** A song is waiting or running: the library analysis waits before its next song. */
    val isBusy: StateFlow<Boolean> = mutableIsBusy.asStateFlow()

    private val mutableStatus = MutableStateFlow(ChordRun.NONE)

    /** Finished or failed since the run began. Changed with [lock]. */
    private var doneInRun = 0

    /**
     * Every song and model asked for and not yet done, in the order they run: the one at work first, then the paused
     * and waiting ones in line; and how many are done. The notification shows it. No jobs only when there is nothing
     * left, so going from one song or model to the next keeps the notification. Changes at most once for each percent.
     */
    val status: StateFlow<ChordRun> = mutableStatus.asStateFlow()

    /** Gets every event, on the thread that works. Returns false when Flutter can't be told. */
    @Volatile var listener: ((ChordEvent) -> Boolean)? = null

    /** Again for a song and model that is already waiting or running: no second job. */
    fun add(request: ChordRequest) {
        val ready = synchronized(lock) {
            val known = unheard?.takeIf { it.request == request }
            unheard = null
            if (known == null) {
                if (allJobs().any { it.request.songId == request.songId && it.request.model == request.model && !it.isCancelled }) return
                val job = Job(request)
                if (request.model == ChordModel.FAST) waiting.add(waitingFast(), job) else waiting.addLast(job)
                updateBusy()
            }
            known
        }
        if (ready != null) send(ready) else schedule()
    }

    /** Both models of the song. Nothing is sent for a cancelled song. */
    fun cancel(songId: Long) = synchronized(lock) {
        allJobs().filter { it.request.songId == songId }.forEach { it.isCancelled = true }
        waiting.removeAll { it.isCancelled }
        updateBusy()
    }

    /** Works until no song waits. [isStopped]: Android wants the work to stop; the song stays first in line. */
    fun runAll(isStopped: () -> Boolean) {
        while (!isStopped()) {
            val job = synchronized(lock) {
                if (running != null) return
                waiting.removeFirstOrNull()?.also { it.hasRun = true; running = it; updateBusy() }
            } ?: return
            val result = run(job, isStopped)
            synchronized(lock) {
                running = null
                if (result != null && !job.isCancelled) doneInRun++
                if (result == null && !job.isCancelled) waiting.add(if (job.request.model == ChordModel.FAST) 0 else waitingFast(), job)
                updateBusy()
            }
            if (result != null && !job.isCancelled) send(result)
        }
    }

    /** Null when it was stopped or cancelled. */
    private fun run(job: Job, isStopped: () -> Boolean): ChordEvent? {
        val request = job.request
        return try {
            val chords = analyse(
                request,
                job.unfinished,
                { done ->
                    val percent = (done * 100).toInt()
                    if (percent > job.lastPercent && !job.isCancelled) {
                        job.lastPercent = percent
                        synchronized(lock) { updateStatus() }
                        send(ChordEvent.Progress(request, done))
                    }
                },
                { job.isCancelled || isStopped() || (request.model == ChordModel.DETAILED && isFastWaiting) },
            )
            ChordEvent.Finished(request, chords)
        } catch (e: CancellationException) {
            null
        } catch (e: Exception) {
            logFailure(request, e)
            ChordEvent.Failed(
                request,
                when (e) {
                    is ModelsMissingException -> ChordFailure.MODEL_MISSING
                    is AudioDecodeException -> ChordFailure.UNREADABLE_SONG
                    else -> ChordFailure.OTHER
                },
            )
        } catch (e: OutOfMemoryError) {
            logFailure(request, e)
            ChordEvent.Failed(request, ChordFailure.NOT_ENOUGH_MEMORY)
        }
    }

    private fun send(event: ChordEvent) {
        val isHeard = listener?.invoke(event) ?: false
        if (!isHeard && event is ChordEvent.Finished) synchronized(lock) { unheard = event }
    }

    /** How many fast songs wait; they stand first in line. */
    private fun waitingFast() = waiting.count { it.request.model == ChordModel.FAST }

    private fun allJobs(): List<Job> = waiting + listOfNotNull(running)

    private fun updateBusy() {
        isFastWaiting = waitingFast() > 0
        val wanted = allJobs().filter { !it.isCancelled }
        mutableIsBusy.value = wanted.isNotEmpty()
        updateStatus()
    }

    /** Called with [lock]. */
    private fun updateStatus() {
        val jobs = (listOfNotNull(running) + waiting).filter { !it.isCancelled }.map { job ->
            ChordJobStatus(
                songId = job.request.songId,
                title = job.request.title,
                model = job.request.model,
                state = when {
                    job === running -> ChordJobState.RUNNING
                    job.hasRun -> ChordJobState.PAUSED
                    else -> ChordJobState.WAITING
                },
                percent = job.lastPercent.coerceIn(0, 100),
            )
        }
        if (jobs.isEmpty()) doneInRun = 0
        mutableStatus.value = ChordRun(jobs, doneInRun)
    }
}
