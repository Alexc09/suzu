package dev.musicplayer.music_player.fullbackup

/** The newest job of an [OneAtATimeJobs]: how far it is, or how it ended. */
interface JobState

/** Also while it waits for its worker. */
interface RunningJobState : JobState {
    /** 0..100. */
    val percent: Int
}
