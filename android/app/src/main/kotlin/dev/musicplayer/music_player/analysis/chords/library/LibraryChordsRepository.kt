package dev.musicplayer.music_player.analysis.chords.library

import android.content.Context
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.SongChords
import dev.musicplayer.music_player.analysis.chords.UnfinishedSong
import dev.musicplayer.music_player.analysis.job.AnalysisInbox
import dev.musicplayer.music_player.analysis.job.MeasuredSong
import dev.musicplayer.music_player.analysis.job.ProcessEnd
import dev.musicplayer.music_player.analysis.job.ProcessEnds
import dev.musicplayer.music_player.analysis.job.SongAtWork
import dev.musicplayer.music_player.system.LowMemory
import java.io.File
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * The run's state and its results, shared by the worker (created by WorkManager) and the Flutter bridge in the same
 * process. Both are on disk after each song. Every change goes through [update], one at a time.
 */
class LibraryChordsRepository(
    private val storage: LibraryChordsStorage,
    /** Songs whose chords wait for Flutter. */
    private val inbox: AnalysisInbox,
    /** This app build (its install or update time). */
    appBuild: Long,
) {
    /** A song that was begun and set aside in this process. */
    private class SetAside(val song: LibraryChordsSong, val model: ChordModel, val unfinished: UnfinishedSong)

    private val mutableState = MutableStateFlow(
        storage.load().let { loaded ->
            LibraryChordsPlan.forgetDeathsOfOtherBuilds(loaded, appBuild).also { if (it != loaded) storage.save(it) }
        },
    )
    private val mutableWaitingCount = MutableStateFlow(inbox.ids().size)

    val state: StateFlow<LibraryChordsState> = mutableState.asStateFlow()

    /** Results not yet taken by Flutter. */
    val waitingCount: StateFlow<Int> = mutableWaitingCount.asStateFlow()

    var scheduledWithCharging: Boolean?
        @Synchronized get() = storage.scheduledWithCharging
        @Synchronized set(value) {
            storage.scheduledWithCharging = value
        }

    /** The worker found nothing to do and ends, which takes it a moment: another run needs another worker. */
    @get:Synchronized
    var isWorkerEnding = false
        private set

    private var taken: SetAside? = null

    /** Up to 45 MB for a long Detailed song. Read it once per call: [letGoOfSetAside] clears it without the lock. */
    @Volatile
    private var setAside: SetAside? = null
    private var hasLookedForDeath = false

    /** The song at work has left the run, or its file has changed: its work is for nothing. Asked very often. */
    @Volatile
    var isTakenSongUnwanted = false
        private set

    @Synchronized
    fun update(transform: (LibraryChordsState) -> LibraryChordsState): LibraryChordsState {
        val next = transform(mutableState.value)
        if (next != mutableState.value) {
            storage.save(next)
            mutableState.value = next
            taken?.let { if (!isWanted(it)) isTakenSongUnwanted = true }
            setAside?.let { if (!isWanted(it)) setAside = null }
        }
        return next
    }

    /**
     * Frees what is known about the song set aside; the run then does that song from its start. For the main thread:
     * without the lock, which is held during writes to disk.
     */
    fun letGoOfSetAside() {
        setAside = null
    }

    private fun isWanted(work: SetAside): Boolean {
        val state = mutableState.value
        val now = state.pending.firstOrNull { it.mediaStoreId == work.song.mediaStoreId }
        return state.isAllowed && state.model == work.model && now != null &&
            LibraryChordsPlan.isSameLength(now.durationMs, work.song.durationMs)
    }

    /** Another run, in place of the one before; results of that one stay. */
    fun start(songs: List<LibraryChordsSong>, model: ChordModel, onlyWhileCharging: Boolean) =
        update { LibraryChordsPlan.start(it, songs, model, onlyWhileCharging) }

    @Synchronized
    fun follow(songs: List<LibraryChordsSong>) {
        val waiting = inbox.ids()
        update { LibraryChordsPlan.follow(it, songs, waiting) }
    }

    /**
     * Counts it when an earlier process ended during a song ([LibraryChordsPlan.diedOn]). Only the first call of a
     * process can find one. Returns the song and the end, for the log.
     */
    @Synchronized
    fun countDeathOnSong(ends: ProcessEnds): Pair<Long, ProcessEnd>? {
        isWorkerEnding = false
        if (hasLookedForDeath) return null
        hasLookedForDeath = true
        val atWork = storage.songAtWork ?: return null
        val end = if (atWork.isStopped) ProcessEnd.OTHER else ends.endOf(atWork.song.pid, atWork.song.startedAtMs)
        update { LibraryChordsPlan.diedOn(it, atWork.song.songId, end) }
        storage.songAtWork = null
        return atWork.song.songId to end
    }

    /** The next song and what is already known about it. Null ends the worker; no song can slip in between. */
    @Synchronized
    fun takeNextOrEnd(pid: Int, nowMs: Long): TakenSong? {
        val state = mutableState.value
        val next = LibraryChordsPlan.next(state)
        isWorkerEnding = next == null
        if (next == null) return null
        val work = setAside?.takeIf { it.song == next && it.model == state.model } ?: SetAside(next, state.model, UnfinishedSong())
        setAside = null
        taken = work
        isTakenSongUnwanted = false
        // A crash in native code can't be caught: the next process finds this note.
        storage.songAtWork = LibrarySongAtWork(SongAtWork(next.mediaStoreId, pid, nowMs))
        return TakenSong(next, state.model, work.unfinished)
    }

    /**
     * The song at work goes on later from where it is. [isStoppedByAndroid]: the process may be ended now without
     * another try, which must count one day.
     */
    @Synchronized
    fun putBack(isStoppedByAndroid: Boolean) {
        val work = taken ?: return
        taken = null
        if (!isTakenSongUnwanted) setAside = work
        val note = storage.songAtWork
        storage.songAtWork = if (isStoppedByAndroid && !isTakenSongUnwanted) note?.copy(isStopped = true) else null
    }

    /**
     * What is known already about a song that this run has set aside, for the user who opens it now. Given away: this
     * run would start it again.
     */
    @Synchronized
    fun giveUnfinished(mediaStoreId: Long, model: ChordModel): UnfinishedSong? {
        val work = setAside?.takeIf { it.song.mediaStoreId == mediaStoreId && it.model == model } ?: return null
        setAside = null
        return work.unfinished
    }

    /**
     * Saves the chords of the song at work. False, and nothing saved, when it is not wanted any more. Throws an
     * IOException when they can't be written; the song then stays in the run.
     */
    @Synchronized
    fun saveTaken(chords: SongChords, measured: MeasuredSong?): Boolean {
        val work = endTaken() ?: return false
        save(work.song, work.model, chords, measured)
        return true
    }

    /** No chords for the song at work. False when it is not wanted any more: then it says nothing about the song. */
    @Synchronized
    fun failTaken(): Boolean {
        val work = endTaken() ?: return false
        update { LibraryChordsPlan.finished(it, work.song.mediaStoreId, hasFailed = true) }
        return true
    }

    private fun endTaken(): SetAside? {
        val work = taken
        taken = null
        storage.songAtWork = null
        return work.takeIf { !isTakenSongUnwanted }
    }

    /** The user asked for the chords of a song that waits here too, and they are there now: no need to do it again. */
    @Synchronized
    fun saveOfUser(mediaStoreId: Long, model: ChordModel, chords: SongChords) {
        val state = mutableState.value
        if (state.model != model) return
        save(state.pending.firstOrNull { it.mediaStoreId == mediaStoreId } ?: return, model, chords, measured = null)
    }

    private fun save(song: LibraryChordsSong, model: ChordModel, chords: SongChords, measured: MeasuredSong?) {
        inbox.write(song.mediaStoreId, LibraryChordsCodec.encode(LibraryChordsResult(model, song.durationMs, chords)))
        mutableWaitingCount.value = inbox.ids().size
        update { LibraryChordsPlan.finished(it, song.mediaStoreId, hasFailed = false, measured = measured) }
    }

    /**
     * The song at work starts again, also when only its tags changed: they move the sound in the file under the decoder.
     * With another sound ([isSoundSame] false) finished chords are dropped too, and those songs are done again.
     */
    @Synchronized
    fun songFilesChanged(mediaStoreIds: List<Long>, isSoundSame: Boolean) {
        storage.songAtWork?.song?.songId?.let { if (it in mediaStoreIds && it != taken?.song?.mediaStoreId) storage.songAtWork = null }
        update { LibraryChordsPlan.songFilesChanged(it, mediaStoreIds) }
        if (taken?.song?.mediaStoreId in mediaStoreIds) isTakenSongUnwanted = true
        if (setAside?.song?.mediaStoreId in mediaStoreIds) setAside = null
        if (isSoundSame) return
        val dropped = results(mediaStoreIds.size, only = mediaStoreIds.toSet())
        confirmResults(mediaStoreIds)
        for ((id, result) in dropped) {
            update { if (it.model == result.model) LibraryChordsPlan.doAgain(it, LibraryChordsSong(id, result.durationMs)) else it }
        }
    }

    /** Up to [maxCount] results by MediaStore id, oldest first. A damaged one is deleted. */
    @Synchronized
    fun results(maxCount: Int, only: Set<Long>? = null): List<Pair<Long, LibraryChordsResult>> {
        val damaged = ArrayList<Long>()
        val results = inbox.read(maxCount, only).mapNotNull { (id, bytes) ->
            LibraryChordsCodec.decode(bytes)?.let { id to it }.also { if (it == null) damaged += id }
        }
        if (damaged.isNotEmpty()) confirmResults(damaged)
        return results
    }

    @Synchronized
    fun confirmResults(mediaStoreIds: List<Long>) {
        inbox.delete(mediaStoreIds)
        mutableWaitingCount.value = inbox.ids().size
    }

    companion object {
        private const val INBOX_FOLDER = "library-chords"

        @Volatile
        private var shared: LibraryChordsRepository? = null

        /** The one repository of this process, as WorkManager creates the worker itself. */
        fun get(context: Context): LibraryChordsRepository = shared ?: synchronized(this) {
            val app = context.applicationContext
            shared ?: LibraryChordsRepository(
                PrefsLibraryChordsStorage(app),
                AnalysisInbox(File(app.noBackupFilesDir, INBOX_FOLDER)),
                app.packageManager.getPackageInfo(app.packageName, 0).lastUpdateTime,
            ).also {
                LowMemory.inThisProcess(app).addListener(it::letGoOfSetAside)
                shared = it
            }
        }
    }
}

/** The song the worker works on now. */
class TakenSong(val song: LibraryChordsSong, val model: ChordModel, val unfinished: UnfinishedSong)
