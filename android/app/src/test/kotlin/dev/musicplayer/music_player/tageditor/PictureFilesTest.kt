package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagEditorHostApi
import dev.musicplayer.music_player.bridge.filePictureOf
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.IOException

@RunWith(RobolectricTestRunner::class)
class PictureFilesTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val folder by lazy { File(temp.root, "pictures") }
    private val files by lazy { PictureFiles(folder) }

    private fun answerBytes(answer: Any): Int = TagEditorHostApi.codec.encodeMessage(listOf(answer))!!.position()

    @Test
    fun manyBigPicturesMakeASmallAnswer() {
        val scans = List(10) { CoverPicture(ByteArray(1_000_000) { 7 }, "image/jpeg") }
        val before = answerBytes(scans.map(::filePictureOf))
        val now = answerBytes(files.write(scans))
        println("Pictures over the bridge: $before bytes as one answer, $now bytes as files")
        assertTrue(before > 10_000_000)
        assertTrue("$now bytes", now < 10_000)
    }

    @Test
    fun aPictureKeepsEveryByteAndField() {
        val pictures = listOf(
            CoverPicture(byteArrayOf(1, 2, -1), "image/png", "Back Cover", "the back"),
            CoverPicture(ByteArray(0), "image/jpeg"),
        )
        val answer = files.write(pictures)
        assertEquals(2, answer.pictures.size)
        for ((file, picture) in answer.pictures.zip(pictures)) {
            assertArrayEquals(picture.data, File(file.path).readBytes())
            assertEquals(picture.data.size.toLong(), file.sizeBytes)
            assertEquals(
                listOf(picture.mimeType, picture.pictureType, picture.description),
                listOf(file.mimeType, file.pictureType, file.description),
            )
        }
    }

    @Test
    fun twoReadsDoNotShareAFolderAndTheNextStartDeletesBoth() {
        val one = files.write(listOf(CoverPicture(byteArrayOf(1), "image/png")))
        val two = files.write(listOf(CoverPicture(byteArrayOf(2), "image/png")))
        assertArrayEquals(byteArrayOf(1), File(one.pictures.single().path).readBytes())
        assertArrayEquals(byteArrayOf(2), File(two.pictures.single().path).readBytes())
        files.deleteLeftovers()
        assertFalse(folder.exists())
    }

    @Test
    fun aSongWithoutPicturesNeedsNoFolder() {
        assertNull(files.write(emptyList()).folder)
        assertFalse(folder.exists())
    }

    @Test
    fun filesThatCanNotBeWrittenAreAnErrorNotASongWithoutPictures() {
        folder.writeText("a file stands where the folder should be")
        assertThrows(IOException::class.java) { files.write(listOf(CoverPicture(byteArrayOf(1), "image/png"))) }
    }
}
