package dev.musicplayer.music_player.songfile

import android.app.Application
import android.net.Uri
import android.provider.MediaStore
import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.OnlySixteenBitsException
import dev.musicplayer.music_player.sound.EffectTargets
import dev.musicplayer.music_player.tageditor.AndroidAudioReader
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.TagWriter
import org.json.JSONArray
import org.json.JSONObject
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/** A made-up song's file. Like the real decoders it wraps whatever is thrown while it gives a piece into its own error. */
class MadeUpSong(
    var samples: FloatArray = SongFileSounds.stereoSong(0.5),
    var type: String = "mp3",
    var trackMimeType: String = "",
    var rateHz: Int = SongFileSounds.RATE_HZ,
    var channels: Int = 2,
    var realBits: Int = 16,
) : OpenSong {
    /** What the file declares; it may be wrong. */
    var declaredFrames: Long? = (samples.size / channels).toLong()
    var isLengthExact = true
    var texts: Map<String, List<String>>? = mapOf("TITLE" to listOf("Old title"), "ARTIST" to listOf("Ann"))
    var stamp = SongStamp(bytes = 5_000, modifiedNs = 1)
    var onStamp: () -> Unit = {}
    var onHeader: () -> Unit = {}
    var onTags: () -> Unit = {}
    var onClose: () -> Unit = {}

    /** Asked before each piece, with its number from 0. */
    var onPieceRead: (Int) -> Unit = {}

    /** The bits asked for, one for each time the song was decoded. */
    val askedBits = ArrayList<SampleBits>()

    /** The piece, from 0, at which the phone's decoder turns out to have only 16 bits. */
    var onlySixteenBitsAt: Int? = null
    var opened = 0
    var closed = 0

    override fun stamp(): SongStamp {
        onStamp()
        return stamp
    }

    override fun header(): SongHeader {
        onHeader()
        return SongHeader(type, trackMimeType, rateHz, channels, lengthUs = null, realBits)
    }

    override fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) {
        askedBits += bits
        onLength(declaredFrames?.let { DeclaredLength(it, isLengthExact) })
        var number = 0
        try {
            SongFileSounds.songOf(samples, channels, rateHz).read { piece ->
                if (bits != SampleBits.SIXTEEN && number == onlySixteenBitsAt) throw OnlySixteenBitsException("made up")
                onPieceRead(number++)
                onPiece(piece)
            }
        } catch (e: OnlySixteenBitsException) {
            throw e
        } catch (e: Exception) {
            throw AudioDecodeException("Could not decode the song: ${e.message}", e)
        }
    }

    override fun tags(): SourceTags {
        onTags()
        return object : SourceTags {
            override fun texts() = this@MadeUpSong.texts
            override fun pictures() = emptyList<CoverPicture>()
        }
    }

    override fun close() {
        closed++
        onClose()
    }
}

/** Keeps the texts in front of the sound, so they go with the file wherever it is copied. */
class TextsInFront : TagWriter {
    var isRefusing = false
    var writes = 0

    override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
        writes++
        if (isRefusing) return false
        val texts = JSONObject(properties.mapValues { JSONArray(it.value) }).toString().toByteArray()
        file.writeBytes(MARK + ByteBuffer.allocate(Int.SIZE_BYTES).putInt(texts.size).array() + texts + soundOf(file.readBytes()))
        return true
    }

    override fun read(file: File) = FileTagSnapshot(textsOf(file.readBytes()), 0, emptyList())

    companion object {
        private val MARK = "TEXTS".toByteArray()

        private fun textBytes(file: ByteArray): Int? =
            if (file.take(MARK.size) == MARK.toList()) ByteBuffer.wrap(file, MARK.size, Int.SIZE_BYTES).getInt() else null

        fun textsOf(file: ByteArray): Map<String, List<String>> {
            val count = textBytes(file) ?: return emptyMap()
            val texts = JSONObject(String(file, MARK.size + Int.SIZE_BYTES, count))
            return texts.keys().asSequence().associateWith { key -> texts.getJSONArray(key).let { all -> List(all.length(), all::getString) } }
        }

        fun soundOf(file: ByteArray): ByteArray =
            textBytes(file)?.let { file.copyOfRange(MARK.size + Int.SIZE_BYTES + it, file.size) } ?: file
    }
}

/** What the header of a WAV of 16 or 24 bits says, and its samples. */
class WavContent(file: ByteArray) {
    private val bytes = ByteBuffer.wrap(TextsInFront.soundOf(file)).order(ByteOrder.LITTLE_ENDIAN)
    val channels = bytes.getShort(22).toInt()
    val rateHz = bytes.getInt(24)
    val bits = bytes.getShort(34).toInt()
    private val sampleBytes = bits / 8
    val frames = bytes.getInt(40) / (sampleBytes * channels)
    val lengthMs get() = frames * 1_000L / rateHz
    val samples get() = FloatArray(frames * channels) {
        // The highest 16 bits stand last.
        val top = bytes.getShort(44 + sampleBytes * it + sampleBytes - 2).toInt()
        if (bits == 16) top / 32_768f else (top * 256 + (bytes.get(44 + 3 * it).toInt() and 0xFF)) / 8_388_608f
    }
}

/**
 * A [SongFileMaker] with a made-up song, both made-up folders, and tags in front of the sound. Every kind is written
 * as a WAV, because the real encoders need a phone. Make it anew for each test.
 */
class MakerKit(val song: MadeUpSong = MadeUpSong()) {
    private val app: Application = RuntimeEnvironment.getApplication()
    val musicFolder: FakeMusicStore = Robolectric.setupContentProvider(FakeMusicStore::class.java, MediaStore.AUTHORITY)
    val pickedFolder: FakePickedFolder = Robolectric.setupContentProvider(FakePickedFolder::class.java, FakePickedFolder.AUTHORITY)
    val unfinished = UnfinishedSongFiles(app, appRun = "this run")
    val writer = TextsInFront()
    val progress = ArrayList<Int?>()
    var openEncoder: (SongFileKind, FileChannel, Int, Int, SampleBits) -> SongEncoder =
        { _, file, rateHz, channels, bits -> WavEncoder(file, rateHz, channels, bits) }
    var open: () -> OpenSong = { song }
    var onSync: () -> Unit = {}
    var onPublisherSync: () -> Unit = {}
    var lengthOnAndroidMs: (File) -> Long? = { WavContent(it.readBytes()).lengthMs }
    var ownTexts: (File) -> Map<String, List<String>>? = { TextsInFront.textsOf(it.readBytes()) }
    var freeBytes = Long.MAX_VALUE
    val codecs = MadeUpCodecs()

    val maker = SongFileMaker(
        songs = {
            open().also { song.opened++ }
        },
        unfinished = unfinished,
        tags = SongFileTags(writer, AndroidAudioReader { lengthOnAndroidMs(it) }, unfinished.tagFolder) { Long.MAX_VALUE },
        publisher = SongFilePublisher(
            app.contentResolver,
            unfinished,
            SongFileTargets(app.contentResolver, app.packageName)::of,
            freeBytesOf = { null },
            syncToDisk = { onPublisherSync() },
        ),
        tagsOf = { file ->
            object : SourceTags {
                override fun texts() = ownTexts(file)
                override fun pictures() = emptyList<CoverPicture>()
            }
        },
        newEffects = { EchoEngine() },
        openEncoder = { kind, file, rateHz, channels, bits -> openEncoder(kind, file, rateHz, channels, bits) },
        syncToDisk = { onSync() },
        freeBytes = { freeBytes },
        codecs = codecs,
        sdkInt = 34,
    )

    fun save(
        fileName: String = NAME,
        treeUri: Uri? = null,
        sound: SongFileSound = PLAIN,
        isCancelled: () -> Boolean = { false },
    ): SongFileOutcome = maker.save(SongFileOrder(SONG, fileName, treeUri, sound, withEqualizer = false), isCancelled) { progress += it }

    fun saveAgain(made: MadeSongFile, fileName: String = NAME, treeUri: Uri? = null, isCancelled: () -> Boolean = { false }): SongFileOutcome =
        maker.saveAgain(made, SongFileOrder(SONG, fileName, treeUri, PLAIN, withEqualizer = false), isCancelled) { progress += it }

    fun files(): Map<String, ByteArray> = musicFolder.filesOnStorage() + pickedFolder.filesOnStorage()

    /** Everything a save keeps for itself: its own copies, its notes, the folder for the tags. */
    fun ownLeftovers(): List<String> =
        unfinished.privateFolder.list().orEmpty().toList() +
            UnfinishedSongFiles(app, appRun = "a later run").fromEarlierRuns().map { "note of ${it.fileName}" } +
            listOfNotNull("tags".takeIf { unfinished.tagFolder.exists() })

    companion object {
        const val NAME = "Song (Slowed).mp3"
        val SONG: Uri = Uri.parse("content://media/external/audio/media/7")
        val PLAIN = SongFileSound(EffectTargets.OFF, PlaybackParameters.DEFAULT, bpm = null)
    }
}
