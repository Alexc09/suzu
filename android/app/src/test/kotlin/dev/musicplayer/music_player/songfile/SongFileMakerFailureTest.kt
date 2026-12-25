package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.system.ErrnoException
import android.system.OsConstants
import dev.musicplayer.music_player.songfile.MakerKit.Companion.NAME
import dev.musicplayer.music_player.songfile.SongFileProblem.FOLDER_UNAVAILABLE
import dev.musicplayer.music_player.songfile.SongFileProblem.NAME_TAKEN
import dev.musicplayer.music_player.songfile.SongFileProblem.NOT_SUPPORTED
import dev.musicplayer.music_player.songfile.SongFileProblem.NO_SPACE
import dev.musicplayer.music_player.songfile.SongFileProblem.SONG_UNREADABLE
import dev.musicplayer.music_player.songfile.SongFileProblem.TOO_LARGE
import dev.musicplayer.music_player.songfile.SongFileProblem.WRITE_FAILED
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.FileNotFoundException
import java.io.IOException

/** A save that fails or is cancelled leaves a whole file or none, and nothing of its own. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileMakerFailureTest {
    private val fullDisk = IOException("write failed", ErrnoException("write", OsConstants.ENOSPC))

    /** Runs [onWrite] before each piece and [onFinish] before the end, on top of an encoder that works. */
    private fun MakerKit.encoderFails(onWrite: () -> Unit = {}, onFinish: () -> Unit = {}) {
        val working = openEncoder
        openEncoder = { kind, file, rateHz, channels, bits ->
            val encoder = working(kind, file, rateHz, channels, bits)
            object : SongEncoder by encoder {
                override fun write(samples: FloatArray, frames: Int) {
                    onWrite()
                    encoder.write(samples, frames)
                }

                override fun finish() {
                    onFinish()
                    encoder.finish()
                }
            }
        }
    }

    private fun assertNothingIsLeft(name: String, kit: MakerKit, files: Set<String> = emptySet()) {
        assertEquals(name, files, kit.files().keys)
        assertEquals(name, emptyList<String>(), kit.ownLeftovers())
        assertEquals("$name: the song is closed", kit.song.opened, kit.song.closed)
    }

    private fun encodeError(reason: SongEncodeException.Reason) = SongEncodeException(reason, "made up")

    @Test
    fun `each step that fails gives its problem and leaves nothing`() {
        val cases = listOf<Triple<String, SongFileProblem, MakerKit.() -> Unit>>(
            Triple("the song can't be looked at", SONG_UNREADABLE) { song.onStamp = { throw ErrnoException("fstat", OsConstants.EIO) } },
            Triple("the header can't be read", SONG_UNREADABLE) { song.onHeader = { throw IllegalArgumentException() } },
            Triple("a kind without an encoder", NOT_SUPPORTED) { song.type = "" },
            Triple("a phone without an encoder for the kind", NOT_SUPPORTED) {
                song.type = "m4a"
                song.trackMimeType = "audio/mp4a-latm"
                codecs.encodesAac = { _, _, _ -> false }
            },
            Triple("the decoder stops halfway", SONG_UNREADABLE) { song.onPieceRead = { if (it == 2) throw IOException("gone") } },
            Triple("a song without sound", SONG_UNREADABLE) { song.samples = FloatArray(0) },
            Triple("the phone has no encoder", NOT_SUPPORTED) { openEncoder = { _, _, _, _, _ -> throw encodeError(SongEncodeException.Reason.NO_ENCODER) } },
            Triple("the encoder does not take the rate", NOT_SUPPORTED) {
                openEncoder = { _, _, _, _, _ -> throw encodeError(SongEncodeException.Reason.FORMAT_NOT_TAKEN) }
            },
            Triple("the encoder breaks", WRITE_FAILED) { encoderFails(onWrite = { throw encodeError(SongEncodeException.Reason.ENCODER_FAILED) }) },
            Triple("the file gets too big for its kind", TOO_LARGE) { encoderFails(onWrite = { throw encodeError(SongEncodeException.Reason.TOO_BIG) }) },
            Triple("the storage is full and says so", NO_SPACE) { encoderFails(onWrite = { throw fullDisk }) },
            Triple("the storage is full and does not say so", NO_SPACE) {
                freeBytes = 1_000
                encoderFails(onWrite = { throw IOException("made up") })
            },
            Triple("the disk is broken", WRITE_FAILED) { encoderFails(onWrite = { throw IOException("made up") }) },
            Triple("the end can't be written", NO_SPACE) { encoderFails(onFinish = { throw fullDisk }) },
            Triple("the own copy does not get to the disk", NO_SPACE) { onSync = { throw fullDisk } },
            Triple("the tags can't be reached", SONG_UNREADABLE) { song.onTags = { throw IOException("gone") } },
            Triple("Android can't play the new file", WRITE_FAILED) { lengthOnAndroidMs = { null } },
        )
        for ((name, problem, breakIt) in cases) {
            val kit = MakerKit().apply(breakIt)
            val outcome = kit.save() as SongFileOutcome.Failed
            assertEquals(name, problem, outcome.problem)
            assertNull(name, outcome.made)
            assertNothingIsLeft(name, kit)
        }
    }

    @Test
    fun `a song that can't be opened is unreadable`() {
        for (error in listOf(FileNotFoundException(), SecurityException(), IllegalStateException())) {
            val kit = MakerKit().apply { open = { throw error } }
            assertEquals(SONG_UNREADABLE, (kit.save() as SongFileOutcome.Failed).problem)
            assertEquals(emptyList<String>(), kit.ownLeftovers())
        }
    }

    @Test
    fun `a song that changes its format is refused, at its own rate and at a new one`() {
        for (rates in listOf(44_100 to 48_000, 22_050 to 24_000, 44_100 to 22_050, 22_050 to 44_100)) {
            val kit = MakerKit()
            kit.open = {
                object : OpenSong by kit.song {
                    override fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) {
                        onLength(null)
                        try {
                            for (rateHz in rates.toList()) onPiece(SoundPiece(FloatArray(8_000), 4_000, 2, rateHz))
                        } catch (e: Exception) {
                            throw IOException("Wrapped, as a decoder does it", e)
                        }
                    }
                }
            }
            assertEquals("$rates", NOT_SUPPORTED, (kit.save() as SongFileOutcome.Failed).problem)
            assertNothingIsLeft("$rates", kit)
        }
    }

    @Test
    fun `a cancel reaches a decoder that gives nothing any more`() {
        val kit = MakerKit()
        var isCancelled = false
        kit.open = {
            object : OpenSong by kit.song {
                override fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) {
                    onLength(null)
                    onPiece(SoundPiece(FloatArray(8_000), 4_000, 2, 44_100))
                    cancelNow()
                    if (isCancelled()) throw IOException("Stopped")
                    throw AssertionError("The decoder would hang here for ever")
                }

                private fun cancelNow() {
                    isCancelled = true
                }
            }
        }
        assertEquals(SongFileOutcome.Cancelled, kit.save(isCancelled = { isCancelled }))
        assertNothingIsLeft("cancelled", kit)
    }

    @Test
    fun `a song that is changed meanwhile is not saved`() {
        val changes = listOf<(MadeUpSong) -> Unit>(
            { song -> song.onPieceRead = { song.stamp = song.stamp.copy(bytes = 6_000) } },
            { song -> song.onTags = { song.stamp = song.stamp.copy(modifiedNs = 2) } },
        )
        for (change in changes) {
            val kit = MakerKit().also { change(it.song) }
            val outcome = kit.save() as SongFileOutcome.Failed
            assertEquals(SONG_UNREADABLE to null, outcome.problem to outcome.made)
            assertNothingIsLeft("changed", kit)
        }
    }

    @Test
    fun `a name for another kind than the song now has is refused before anything is written`() {
        val kit = MakerKit().apply { song.type = "flac" }
        var wasDecoded = false
        kit.song.onPieceRead = { wasDecoded = true }
        assertEquals(SONG_UNREADABLE, (kit.save("Song.mp3") as SongFileOutcome.Failed).problem)
        assertEquals(false, wasDecoded)
        assertNothingIsLeft("another kind", kit)
    }

    @Test
    fun `an error while the song is closed does not lose the file`() {
        val kit = MakerKit().apply { song.onClose = { throw IOException("made up") } }
        assertTrue(kit.save() is SongFileOutcome.Saved)
        assertNothingIsLeft("closed", kit, setOf(NAME))
    }

    /** Cancels when it is asked for the first, second, third... time, until a save gets through. */
    @Test
    fun `a cancel at any moment leaves nothing`() {
        val reached = LinkedHashSet<Int?>()
        var askedAt = 1
        while (true) {
            val kit = MakerKit()
            var asked = 0
            val outcome = kit.save { ++asked >= askedAt }
            if (outcome is SongFileOutcome.Saved) break
            assertEquals("Asked $askedAt times", SongFileOutcome.Cancelled, outcome)
            assertNothingIsLeft("Asked $askedAt times", kit)
            reached += kit.progress.lastOrNull()
            askedAt++
        }
        // Before the start, in the sound, at the tags, while copying and just before the file gets its name.
        assertTrue("Only $reached", reached.containsAll(listOf(null, 0, 95, 97, 99)))
    }

    @Test
    fun `a cancel during the tags waits for one try at most`() {
        val kit = MakerKit().apply { writer.isRefusing = true }
        assertEquals(SongFileOutcome.Cancelled, kit.save(isCancelled = { kit.writer.writes > 0 }))
        assertEquals(1, kit.writer.writes)
        assertNothingIsLeft("cancelled", kit)
    }

    @Test
    fun `a cancel after the file has its name comes too late`() {
        val kit = MakerKit()
        assertTrue(kit.save { NAME in kit.files() } is SongFileOutcome.Saved)
        assertNothingIsLeft("too late", kit, setOf(NAME))
    }

    @Test
    fun `whatever fails after the cancel, it was cancelled`() {
        val failures = listOf<(MakerKit, () -> Unit) -> Unit>(
            { kit, cancel -> kit.song.onTags = { cancel(); throw IOException("made up") } },
            { kit, cancel -> kit.onPublisherSync = { cancel(); throw fullDiskError() } },
        )
        for (failure in failures) {
            val kit = MakerKit()
            var isCancelled = false
            failure(kit) { isCancelled = true }
            assertEquals(SongFileOutcome.Cancelled, kit.save { isCancelled })
            assertNothingIsLeft("cancelled", kit)
        }
    }

    private fun fullDiskError() = ErrnoException("fsync", OsConstants.ENOSPC)

    private fun failedCopy(kit: MakerKit, problem: SongFileProblem, treeUri: Uri? = null): MadeSongFile {
        val outcome = kit.save(treeUri = treeUri) as SongFileOutcome.Failed
        assertEquals(problem, outcome.problem)
        // The song is gone, and is not needed any more.
        kit.open = { throw FileNotFoundException() }
        return checkNotNull(outcome.made)
    }

    @Test
    fun `after a failed copy the same name only copies`() {
        val kit = MakerKit()
        kit.onPublisherSync = { throw fullDiskError() }
        var made = failedCopy(kit, NO_SPACE)
        assertEquals(emptySet<String>(), kit.files().keys)
        made = checkNotNull((kit.saveAgain(made) as SongFileOutcome.Failed).made)
        kit.onPublisherSync = {}
        kit.progress.clear()
        assertTrue(kit.saveAgain(made) is SongFileOutcome.Saved)
        assertEquals(listOf<Int?>(97, 99, 100), kit.progress)
        assertEquals(1, kit.writer.writes)
        assertArrayEquals(kit.song.samples, WavContent(kit.files().getValue(NAME)).samples, 2 / 32_768f)
        assertNothingIsLeft("again", kit, setOf(NAME))
    }

    @Test
    fun `another name is another title, and the other tags stay`() {
        val kit = MakerKit()
        kit.musicFolder.addFile(NAME, byteArrayOf(1))
        val made = failedCopy(kit, NAME_TAKEN)
        val saved = kit.saveAgain(made, "Second.mp3") as SongFileOutcome.Saved
        assertEquals("Second.mp3", saved.file.fileName)
        assertEquals(emptySet<SongFileTagPart>(), saved.missingTags)
        val file = kit.files().getValue("Second.mp3")
        assertEquals(mapOf("TITLE" to listOf("Second"), "ARTIST" to listOf("Ann")), TextsInFront.textsOf(file))
        assertEquals(kit.song.samples.size / 2, WavContent(file).frames)
        assertArrayEquals(byteArrayOf(1), kit.files().getValue(NAME))
        assertNothingIsLeft("another name", kit, setOf(NAME, "Second.mp3"))
    }

    @Test
    fun `a song edited after a failed copy is saved as it is now`() {
        val kit = MakerKit()
        kit.musicFolder.addFile(NAME, byteArrayOf(1))
        val made = failedCopy(kit, NAME_TAKEN)
        kit.open = { kit.song }
        kit.song.texts = mapOf("TITLE" to listOf("Old title"), "ARTIST" to listOf("Bea"))
        kit.song.stamp = SongStamp(bytes = 6_000, modifiedNs = 2)
        assertTrue(kit.saveAgain(made, "Second.mp3") is SongFileOutcome.Saved)
        val file = kit.files().getValue("Second.mp3")
        assertEquals(mapOf("TITLE" to listOf("Second"), "ARTIST" to listOf("Bea")), TextsInFront.textsOf(file))
        assertNothingIsLeft("edited", kit, setOf(NAME, "Second.mp3"))
    }

    @Test
    fun `a new title that can't be written leaves the old tags and is told`() {
        val problems = listOf<(MakerKit) -> Unit>({ it.ownTexts = { null } }, { it.writer.isRefusing = true })
        for (problem in problems) {
            val kit = MakerKit()
            kit.musicFolder.addFile(NAME, byteArrayOf(1))
            val made = failedCopy(kit, NAME_TAKEN)
            problem(kit)
            val saved = kit.saveAgain(made, "Second.mp3") as SongFileOutcome.Saved
            assertEquals(setOf(SongFileTagPart.TITLE), saved.missingTags)
            assertEquals(listOf("Ann"), TextsInFront.textsOf(kit.files().getValue("Second.mp3"))["ARTIST"])
        }
    }

    @Test
    fun `a wav under another name lacks no tags`() {
        val kit = MakerKit(MadeUpSong(type = "wav")).apply { ownTexts = { null } }
        kit.musicFolder.addFile("Song.wav", byteArrayOf(1))
        val made = checkNotNull((kit.save("Song.wav") as SongFileOutcome.Failed).made)
        assertEquals(emptySet<SongFileTagPart>(), (kit.saveAgain(made, "Second.wav") as SongFileOutcome.Saved).missingTags)
    }

    @Test
    fun `another folder takes the file when the first one is gone`() {
        val kit = MakerKit()
        kit.pickedFolder.isOutOfReach = true
        val made = failedCopy(kit, FOLDER_UNAVAILABLE, FakePickedFolder.TREE)
        assertTrue(kit.saveAgain(made, treeUri = null) is SongFileOutcome.Saved)
        assertEquals(setOf(NAME), kit.musicFolder.filesOnStorage().keys)
    }

    @Test
    fun `giving up after a failed copy leaves nothing`() {
        val forgotten = MakerKit().apply { onPublisherSync = { throw fullDiskError() } }
        forgotten.maker.forget(failedCopy(forgotten, NO_SPACE))
        assertNothingIsLeft("forgotten", forgotten)

        val cancelled = MakerKit().apply { onPublisherSync = { throw fullDiskError() } }
        val made = failedCopy(cancelled, NO_SPACE)
        assertEquals(SongFileOutcome.Cancelled, cancelled.saveAgain(made, "Second.mp3") { true })
        assertNothingIsLeft("cancelled", cancelled)
    }

    @Test
    fun `another try can't make another kind of file`() {
        val kit = MakerKit().apply { onPublisherSync = { throw fullDiskError() } }
        val made = failedCopy(kit, NO_SPACE)
        assertThrows(IllegalArgumentException::class.java) { kit.saveAgain(made, "Song.flac") }
        kit.maker.forget(made)
    }
}
