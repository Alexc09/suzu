package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongFileTagPart.PICTURES
import dev.musicplayer.music_player.songfile.SongFileTagPart.TEXTS
import dev.musicplayer.music_player.songfile.SongFileTagPart.TITLE
import dev.musicplayer.music_player.tageditor.AndroidAudioReader
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.TagWriter
import dev.musicplayer.music_player.trim.TestOgg
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.nio.ByteBuffer
import kotlin.random.Random

/** Files as tag writers leave them, good and damaged. Android finds the right length in all of them. */
class SoundBetweenTagsTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val cover = CoverPicture(byteArrayOf(1, 2, 3), "image/png")

    /** Behind the sync bytes of a frame. */
    private val mp3Sound = byteArrayOf(-1, -5) + Random(1).nextBytes(200_000)
    private val flacSound = byteArrayOf(-1, -8) + Random(2).nextBytes(200_000)
    private val m4aSound = Random(3).nextBytes(200_000)

    /** Larger than what is compared at once. */
    private val m4aIndex = Random(4).nextBytes(150_000)

    /** As the app writes it, with 200,000 bytes and more of made-up packets. */
    private val opusSong = MadeUpFile().also { file ->
        PacketEncoder("Opus", TestOgg.RATE, 2, OpusFile(file, 2)) {
            ReplayedPacketCodec(2, TestOgg.opusHead(), TestOgg.PACKET_SAMPLES) { TestOgg.opusPacket(it).copyOf(500) }
        }.apply { writeAll(FloatArray(2 * 500_000), 2, 4_096) }.finish()
    }.bytes
    private val streamInfo = flacBlock(type = 0, bytes = 34)

    private fun id3v2(bytes: Int): ByteArray {
        val size = ByteArray(4) { (bytes shr (7 * (3 - it)) and 0x7F).toByte() }
        return "ID3".toByteArray() + byteArrayOf(4, 0, 0) + size + ByteArray(bytes)
    }

    private fun id3v1() = "TAG".toByteArray() + ByteArray(125) { 'a'.code.toByte() }

    private fun flacBlock(type: Int, bytes: Int, isLast: Boolean = false): ByteArray =
        ByteBuffer.allocate(4 + bytes).putInt(((if (isLast) 0x80 or type else type) shl 24) or bytes).array()

    private fun flac(vararg blocks: ByteArray, sound: ByteArray = flacSound): ByteArray =
        blocks.fold("fLaC".toByteArray() + streamInfo, ByteArray::plus) + flacBlock(type = 4, bytes = 40, isLast = true) + sound

    private fun box(name: String, vararg contents: ByteArray): ByteArray {
        val content = contents.fold(ByteArray(0), ByteArray::plus)
        return ByteBuffer.allocate(8 + content.size).putInt(8 + content.size).put(name.toByteArray()).put(content).array()
    }

    /** As the muxer leaves it: the index behind the sound. TagLib puts new tags in front in the "moov" box. */
    private fun m4a(tags: ByteArray = ByteArray(0), sound: ByteArray = m4aSound, index: ByteArray = m4aIndex, beforeSound: ByteArray = ByteArray(0)) =
        box("ftyp", "M4A ".toByteArray()) + beforeSound + box("mdat", sound) + box("moov", tags, box("mvhd", ByteArray(100)), box("trak", index))

    private fun m4aTags(bytes: Int) = box("udta", box("meta", ByteArray(bytes)))

    private fun withoutEnd(file: ByteArray) = file.copyOf(file.size - END_BYTES)

    private fun withEmptyEnd(file: ByteArray) = withoutEnd(file).copyOf(file.size)

    /** Tags [song]; the writer leaves what [write] gives, which is null when it refuses. */
    private fun tag(song: ByteArray, ending: String, write: (withPictures: Boolean) -> ByteArray?): Pair<Set<SongFileTagPart>, ByteArray> {
        val file = temp.newFile().apply { writeBytes(song) }
        var kept = FileTagSnapshot(emptyMap(), 0, emptyList())
        val writer = object : TagWriter {
            override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
                file.writeBytes(write(pictures != null) ?: return false)
                kept = FileTagSnapshot(properties, 0, pictures.orEmpty())
                return true
            }

            override fun read(file: File) = kept
        }
        val source = object : SourceTags {
            override fun texts() = mapOf("ARTIST" to listOf("Ann"))
            override fun pictures() = listOf(cover)
        }
        val result = SongFileTags(writer, AndroidAudioReader { LENGTH_MS }, File(temp.root, "work")) { Long.MAX_VALUE }
            .copyTo(file, "New name.$ending", source, SoundChange(1.0, isPitchChanged = false), LENGTH_MS)
        return result.missing to file.readBytes()
    }

    private fun assertTaken(what: String, song: ByteArray, tagged: ByteArray, ending: String) {
        val (missing, file) = tag(song, ending) { tagged }
        assertEquals(what, emptySet<SongFileTagPart>(), missing)
        assertArrayEquals(what, tagged, file)
    }

    private fun assertRefused(what: String, song: ByteArray, tagged: ByteArray, ending: String) {
        val (missing, file) = tag(song, ending) { tagged }
        assertEquals(what, setOf(TITLE, TEXTS, PICTURES), missing)
        assertArrayEquals(what, song, file)
    }

    @Test
    fun aGoodMp3IsTaken() {
        val tagged = id3v2(3_000) + mp3Sound
        assertTaken("first tags", mp3Sound, tagged, "mp3")
        assertTaken("an ID3v1 at the end", mp3Sound, tagged + id3v1(), "mp3")
        // "Try again" with another name writes over the tags of the first time.
        assertTaken("larger tags", tagged, id3v2(90_000) + mp3Sound, "mp3")
        assertTaken("smaller tags without padding", tagged, id3v2(200) + mp3Sound, "mp3")
        assertTaken("no ID3v1 any more", tagged + id3v1(), tagged, "mp3")
        assertTaken("two tags become one", id3v2(50) + tagged, tagged, "mp3")
        val short = mp3Sound.copyOf(1_000)
        assertTaken("a sound shorter than what is compared", short, id3v2(3_000) + short, "mp3")
    }

    @Test
    fun aGoodFlacIsTaken() {
        val song = flac()
        val largePicture = flacBlock(type = 6, bytes = 9_000_000)
        val padding = flacBlock(type = 1, bytes = 4_096)
        assertTaken("a large picture", song, flac(largePicture, padding), "flac")
        assertTaken("a large picture goes", flac(largePicture, padding), song, "flac")
        assertTaken("an ID3v2 in front", song, id3v2(300) + flac(padding), "flac")
    }

    @Test
    fun aDamagedMp3IsRefused() {
        val good = id3v2(3_000) + mp3Sound
        for (song in listOf(mp3Sound, good)) {
            assertRefused("the end is missing", song, withoutEnd(good), "mp3")
            assertRefused("the end is empty", song, withEmptyEnd(good), "mp3")
            assertRefused("the end is missing before an ID3v1", song, withoutEnd(good) + id3v1(), "mp3")
            assertRefused("the end is empty before an ID3v1", song, withEmptyEnd(good) + id3v1(), "mp3")
            // Larger than the song all the same.
            assertRefused("large tags hide the loss", song, id3v2(500_000) + withoutEnd(mp3Sound), "mp3")
        }
        assertRefused("nothing but a tag", mp3Sound, id3v2(3_000), "mp3")
    }

    @Test
    fun aDamagedFlacIsRefused() {
        val good = flac(flacBlock(type = 6, bytes = 300_000))
        for (song in listOf(flac(), good)) {
            assertRefused("the end is missing", song, withoutEnd(good), "flac")
            assertRefused("the end is empty", song, withEmptyEnd(good), "flac")
            assertRefused("the blocks are cut off", song, good.copyOf(100_000), "flac")
        }
    }

    @Test
    fun aGoodM4aIsTaken() {
        val tagged = m4a(m4aTags(90_000))
        assertTaken("first tags", m4a(), tagged, "m4a")
        assertTaken("larger tags", tagged, m4a(m4aTags(300_000)), "m4a")
        assertTaken("smaller tags", tagged, m4a(m4aTags(200)), "m4a")
        assertTaken("free room at the end", m4a(), tagged + box("free", ByteArray(1_000)), "m4a")
    }

    @Test
    fun aDamagedM4aIsRefused() {
        val tags = m4aTags(90_000)
        val good = m4a(tags)
        val changedIndex = m4aIndex.copyOf().also { it[100_000]++ }
        for (song in listOf(m4a(), m4a(m4aTags(300)))) {
            assertRefused("the end is missing", song, withoutEnd(good), "m4a")
            assertRefused("the index is missing", song, box("ftyp", "M4A ".toByteArray()) + box("mdat", m4aSound), "m4a")
            assertRefused("the index is empty", song, withEmptyEnd(good), "m4a")
            assertRefused("the last packets are missing", song, m4a(tags, sound = withoutEnd(m4aSound)), "m4a")
            assertRefused("the last packets are empty", song, m4a(tags, sound = withEmptyEnd(m4aSound)), "m4a")
            assertRefused("the index is another one", song, m4a(tags, index = changedIndex), "m4a")
            assertRefused("the index is cut", song, m4a(tags, index = withoutEnd(m4aIndex)), "m4a")
            assertRefused("the sound is at another place", song, m4a(tags, beforeSound = box("free", ByteArray(10))), "m4a")
            assertRefused("it is no M4A any more", song, id3v2(3_000) + mp3Sound, "m4a")
        }
    }

    /** Tags on one page or on many. */
    private fun opusTags(bytes: Int) = TaggedOpus.tagsPacket("TITLE=" + "a".repeat(bytes))

    private fun opus(tagBytes: Int = 0) = TaggedOpus.withTags(opusSong, opusTags(tagBytes))

    private fun changedPage(file: ByteArray, fromTheEnd: Int, change: (TestOgg.Page) -> ByteArray): ByteArray {
        val pages = TestOgg.pagesOf(file)
        return TestOgg.join(pages.mapIndexed { i, page -> if (i == pages.size - fromTheEnd) change(page) else page.written() })
    }

    private fun TestOgg.Page.written(
        flags: Int = this.flags, granule: Long = this.granule, sequence: Int = this.sequence, body: ByteArray = this.body,
    ) = TestOgg.page(flags, granule, sequence, segments, body, serial)

    @Test
    fun aGoodOpusIsTaken() {
        assertTaken("first tags", opusSong, opus(100), "opus")
        assertTaken("first tags with a cover", opusSong, opus(300_000), "opus")
        assertTaken("larger tags", opus(100), opus(90_000), "opus")
        assertTaken("smaller tags", opus(90_000), opus(100), "opus")
        // A page of tags that is full, so its last segment ends the packet with 0 bytes.
        assertTaken("tags of whole segments", opusSong, opus(32 * 255 - opusTags(0).size), "opus")
    }

    @Test
    fun aDamagedOpusIsRefused() {
        val good = opus(90_000)
        val pages = TestOgg.pagesOf(good)
        val lastBytes = pages.last().written().size
        for (song in listOf(opusSong, opus(300))) {
            fun refused(what: String, tagged: ByteArray) = assertRefused(what, song, tagged, "opus")
            refused("the end is missing", withoutEnd(good))
            refused("the end is empty", withEmptyEnd(good))
            refused("the last page is missing", good.copyOf(good.size - lastBytes))
            refused("something is behind the last page", good + ByteArray(10))
            refused("a page in the middle is missing", changedPage(good, 5) { ByteArray(0) })
            refused("a page has the wrong number", changedPage(good, 5) { it.written(sequence = it.sequence - 1) })
            refused("a page has the wrong checksum", changedPage(good, 5) { page -> page.written().also { it[22]++ } })
            refused("a packet in the middle is another one", changedPage(good, 5) { page -> page.written(body = page.body.copyOf().also { it[9]++ }) })
            refused("a page has another time", changedPage(good, 5) { it.written(granule = it.granule + 1) })
            refused("the song's end is another one", changedPage(good, 1) { it.written(granule = it.granule + 1) })
            refused("the last page is not marked", changedPage(good, 1) { it.written(flags = 0) })
            refused("the silence in front is another one", changedPage(good, pages.size) { page -> page.written(body = page.body.copyOf().also { it[10]++ }) })
            refused("the sound is missing", TestOgg.join(pages.take(3).map { it.written() }))
            refused("the tags are cut off", good.copyOf(5_000))
            refused("it is no Opus any more", id3v2(3_000) + mp3Sound)
            refused("nothing is left", ByteArray(0))
        }
    }

    @Test
    fun aFileThatIsOnlyGoodWithoutPicturesIsTakenWithoutThem() {
        val good = id3v2(200) + mp3Sound
        for (song in listOf(mp3Sound, id3v2(3_000) + mp3Sound)) {
            val (missing, file) = tag(song, "mp3") { withPictures -> if (withPictures) withoutEnd(id3v2(3_000) + mp3Sound) else good }
            assertEquals(setOf(PICTURES), missing)
            assertArrayEquals(good, file)
        }
    }

    @Test
    fun anUnknownKindIsNotChecked() {
        val song = "    ftypM4A ".toByteArray() + mp3Sound
        assertTaken("unknown", song, song.copyOf(5_000), "m4a")
    }

    private companion object {
        const val LENGTH_MS = 2_000L
        const val END_BYTES = 64 * 1024
    }
}
