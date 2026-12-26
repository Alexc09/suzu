package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.util.concurrent.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** [title] names the song in the notification. */
data class ChordRequest(val songId: Long, val uri: String, val model: ChordModel, val title: String = "") {
    val mediaStoreId: Long? get() = mediaStoreIdOf(uri)
}

/** A song of the library: its uri ends with its MediaStore id. */
internal fun mediaStoreIdOf(uri: String): Long? = uri.substringAfterLast('/').toLongOrNull()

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
 * (minutes): a detailed song that is running pauses for it and then goes on. Songs and results live only in memory: if
 * Android ends the app's process, the songs not done and the results the app has not taken yet are gone, and the
 * user's next press starts again.
 *
 * [schedule] makes someone call [runAll] on a background thread ([ChordWorker]), or tells that nobody will. Thread-safe.
 */
class ChordJobs(
    private val schedule: (onFailure: (Throwable) -> Unit) -> Unit,
    private val analyse: (ChordRequest, UnfinishedSong, onProgress: (Double) -> Unit, isCancelled: () -> Boolean) -> SongChords,
    private val logFailure: (ChordRequest, Throwable) -> Unit = { _, _ -> },
) {
    private class Job(val request: ChordRequest) {
        @Volatile var isCancelled = false
        @Volatile var lastPercent = -1

        /** Taken from the line at least once: if it waits again, it is paused. */
        @Volatile var hasRun = false

        /** Goes away with the job, so a cancelled or finished song keeps no memory. */
        @Volatile var unfinished = UnfinishedSong()
    }

    private val lock = Any()
    private val waiting = ArrayDeque<Job>()
    private var running: Job? = null
    @Volatile private var isFastWaiting = false

    /** Finished while nothing listened, oldest first; the next [listener] gets them all. Changed with [lock]. */
    private val unheard = LinkedHashMap<Pair<Long, ChordModel>, ChordEvent.Finished>()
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

    /**
     * Gets every event, on the thread that works. A new one first gets, on the caller's thread and each once, the
     * chords that finished while there was none.
     */
    var listener: ((ChordEvent) -> Unit)? = null
        get() = synchronized(lock) { field }
        set(value) {
            val missed = synchronized(lock) {
                field = value
                if (value == null) emptyList() else unheard.values.toList().also { unheard.clear() }
            }
            missed.forEach { value?.invoke(it) }
        }

    /** [from] could not hand [event] to the app: it is kept, or goes to the listener that has come since. */
    fun giveBack(event: ChordEvent.Finished, from: (ChordEvent) -> Unit) {
        val next = synchronized(lock) {
            listener.takeIf { it !== from }.also { if (it == null) keepUnheard(event) }
        }
        next?.invoke(event)
    }

    /** Again for a song and model that is already waiting or running: no second job. */
    fun add(request: ChordRequest) {
        synchronized(lock) {
            if (allJobs().any { it.request.songId == request.songId && it.request.model == request.model && !it.isCancelled }) return
            val job = Job(request)
            if (request.model == ChordModel.FAST) waiting.add(waitingFast(), job) else waiting.addLast(job)
            updateBusy()
        }
        schedule(::notScheduled)
    }

    /** Nobody will work on the waiting songs (the storage is full), unless a worker is at it now: that one takes them all. */
    private fun notScheduled(error: Throwable) {
        val dropped = synchronized(lock) {
            if (running != null) return
            waiting.toList().also {
                waiting.clear()
                updateBusy()
            }
        }
        dropped.forEach { job ->
            logFailure(job.request, error)
            send(ChordEvent.Failed(job.request, ChordFailure.OTHER))
        }
    }

    /** Both models of the song. Nothing is sent for a cancelled song. */
    fun cancel(songId: Long) = synchronized(lock) {
        unheard.keys.removeAll { it.first == songId }
        allJobs().filter { it.request.songId == songId }.forEach { it.isCancelled = true }
        waiting.removeAll { it.isCancelled }
        updateBusy()
    }

    /**
     * The files of these songs changed, their tags too: a song that is begun starts again from the new file, and what
     * comes out of the old one is dropped. Results that are out already stay.
     */
    fun songFilesChanged(mediaStoreIds: Collection<Long>) = synchronized(lock) {
        allJobs().filter { it.request.mediaStoreId in mediaStoreIds }.forEach { it.unfinished.isOutdated = true }
    }

    /** Works until no song waits. [isStopped]: Android wants the work to stop; the song stays first in line. */
    fun runAll(isStopped: () -> Boolean) {
        while (!isStopped()) {
            val job = synchronized(lock) {
                if (running != null) return
                waiting.removeFirstOrNull()?.also {
                    it.hasRun = true
                    if (it.unfinished.isOutdated) {
                        it.unfinished = UnfinishedSong()
                        it.lastPercent = -1
                    }
                    running = it
                    updateBusy()
                }
            } ?: return
            val outcome = run(job, isStopped)
            val result = synchronized(lock) {
                running = null
                val result = outcome.takeUnless { job.unfinished.isOutdated }
                if (result != null && !job.isCancelled) doneInRun++
                if (result == null && !job.isCancelled) waiting.add(if (job.request.model == ChordModel.FAST) 0 else waitingFast(), job)
                updateBusy()
                result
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
                    if (percent > job.lastPercent && !job.isCancelled && !job.unfinished.isOutdated) {
                        job.lastPercent = percent
                        synchronized(lock) { updateStatus() }
                        send(ChordEvent.Progress(request, done))
                    }
                },
                { job.isCancelled || job.unfinished.isOutdated || isStopped() || (request.model == ChordModel.DETAILED && isFastWaiting) },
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
        val told = synchronized(lock) {
            listener.also { if (it == null && event is ChordEvent.Finished) keepUnheard(event) }
        }
        told?.invoke(event)
    }

    /** Called with [lock]. */
    private fun keepUnheard(event: ChordEvent.Finished) {
        val key = event.request.songId to event.request.model
        unheard.remove(key)
        unheard[key] = event
        if (unheard.size > MAX_UNHEARD) unheard.remove(unheard.keys.first())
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

    private companion object {
        /**
         * Results kept while nothing listens; past it the oldest goes and is worked out again when asked for. One is
         * well under 100 KB (some hundred chords and beats), and Detailed takes minutes a song: this is hours of work.
         */
        const val MAX_UNHEARD = 200
    }
}
