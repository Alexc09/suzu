package dev.musicplayer.music_player.fullbackup

import java.io.ByteArrayOutputStream
import java.util.zip.Deflater

/** A made-up song: starts like an MP3, then [seed]'s bytes. */
internal fun madeUpSong(seed: Int, size: Int = 300_000) = "ID3".toByteArray() + madeUpBytes(seed, size - 3)

internal val RESTORE_LIMITS = RestoreLimits(
    DIRECTORY_LIMITS,
    MusicListLimits(maxBytes = 100_000, maxSongs = 100, names = NAME_RULES),
    smallFileBytes = mapOf("backup.json" to 5_000L, "analysis.json" to 5_000L, "embeddings.bin" to 5_000L, "chords.json" to 5_000L),
)

internal val SMALL_FILES = mapOf("backup.json" to madeUpBytes(1, 3_000), "analysis.json" to madeUpBytes(2, 2_000))

/** A full backup of [songs] (path to bytes) and [lyrics] (path of the song to bytes). [changeList] and [damaged] (entry names) make a hostile or broken one. */
internal fun fullBackup(
    songs: List<Pair<String, ByteArray>>,
    smallFiles: Map<String, ByteArray> = SMALL_FILES,
    changeList: (MusicList) -> MusicList = { it },
    damaged: Set<String> = emptySet(),
    lyrics: Map<String, ByteArray> = emptyMap(),
): ByteArray {
    val planned = FullBackupPlan(NAME_RULES).plan(songs.map { it.first })
    fun lyricsEntryOf(plan: PlannedSong) = plan.entry.substringBeforeLast('.') + ".lrc"
    val list = MusicList(
        planned.zip(songs) { plan, (path, bytes) ->
            ListedSong(
                plan.entry, path, plan.relativePath, plan.fileName, bytes.size.toLong(), crcOf(bytes),
                lyrics[path]?.let { ListedLyrics(lyricsEntryOf(plan), it.size.toLong(), crcOf(it)) },
            )
        },
        leftOut = emptyList(),
    )
    val json = ByteArrayOutputStream().also { changeList(list).write(it) }.toByteArray()
    val files = smallFiles + planned.zip(songs) { plan, song -> plan.entry to song.second } +
        planned.mapNotNull { plan -> lyrics[plan.path]?.let { lyricsEntryOf(plan) to it } } + (MusicList.FILE_NAME to json)
    val zip = javaZip(files, level = Deflater.NO_COMPRESSION, isStored = true)
    for (name in damaged) {
        val entry = directoryOf(zip).find(name)!!
        // The last byte of the file.
        val at = (entry.endLimit - 1).toInt()
        zip[at] = (zip[at] + 1).toByte()
    }
    return zip
}
