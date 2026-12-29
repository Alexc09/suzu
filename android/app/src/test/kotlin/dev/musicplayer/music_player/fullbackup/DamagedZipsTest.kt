package dev.musicplayer.music_player.fullbackup

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException
import java.util.zip.Deflater
import java.util.zip.ZipFile
import kotlin.random.Random

/** Thousands of zips with random damage, read by this app's reader and by java.util.zip.ZipFile. */
class DamagedZipsTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val files = mapOf(
        "backup.json" to madeUpBytes(1, 300),
        "music/Music/Pop/one.mp3" to madeUpBytes(2, 3_000),
        "music/Music/Café/曲.flac" to Random(1).nextBytes(2_000),
        "music/empty.ogg" to ByteArray(0),
    )

    private fun wholeZips(): List<ByteArray> = listOf(
        javaZip(files),
        javaZip(files, Deflater.NO_COMPRESSION),
        javaZip(files, isStored = true),
        handMadeZip(*files.map { HandMadeFile(it.key, it.value, isZip64 = true) }.toTypedArray()),
    )

    private fun damage(zip: ByteArray, random: Random): ByteArray {
        // Half of the time in the last part, where the list of files is.
        fun place(size: Int) = if (random.nextBoolean()) random.nextInt(size) else maxOf(0, size - 1 - random.nextInt(450))
        return when (random.nextInt(6)) {
            0 -> zip.copyOf(random.nextInt(zip.size))
            1 -> place(zip.size).let { at -> zip.copyOf(at) + random.nextBytes(random.nextInt(1, 60)) + zip.copyOfRange(at, zip.size) }
            2 -> place(zip.size).let { at -> zip.copyOf(at) + zip.copyOfRange(minOf(zip.size, at + random.nextInt(1, 60)), zip.size) }
            else -> zip.copyOf().also { bytes ->
                repeat(random.nextInt(1, 5)) {
                    bytes[place(bytes.size)] = if (random.nextBoolean()) random.nextInt().toByte() else LIKELY.random(random)
                }
            }
        }
    }

    /** Null when Java refuses the zip; no bytes for a file it can't read. */
    private fun readWithJava(file: File): List<Pair<String, ByteArray?>>? =
        try {
            ZipFile(file).use { zip ->
                zip.entries().toList().map { entry ->
                    entry.name to try {
                        zip.getInputStream(entry)?.use { it.readNBytes(MOST_BYTES) }?.takeIf { it.size < MOST_BYTES }
                    } catch (e: IOException) {
                        null
                    }
                }
            }
        } catch (e: IOException) {
            null
        } catch (e: IllegalArgumentException) {
            null
        }

    @Test(timeout = 300_000)
    fun neverGivesOtherBytesThanJava() {
        val zips = wholeZips()
        for (zip in zips) {
            assertEquals(files.keys.toList(), directoryOf(zip).entries.map { it.name })
        }
        var refused = 0
        var readFiles = 0
        var onlyJavaRefused = 0
        for (seed in 0 until ZIPS) {
            val random = Random(seed)
            val zip = damage(zips[seed % zips.size], random)
            val directory = try {
                directoryOf(zip)
            } catch (e: UnreadableZipException) {
                refused++
                continue
            }
            val file = File(folder.root, "damaged.zip").apply { writeBytes(zip) }
            val byJava = readWithJava(file)
            if (byJava == null) onlyJavaRefused++
            directory.entries.forEachIndexed { index, entry ->
                if (entry.problem != null) return@forEachIndexed
                val content = try {
                    readEntry(zip, entry)
                } catch (e: UnreadableZipException) {
                    return@forEachIndexed
                }
                readFiles++
                assertTrue("Zip $seed: ${entry.name} has made-up bytes", files.values.any { it.contentEquals(content) })
                if (byJava != null) {
                    val (name, javaContent) = byJava[index]
                    assertEquals("Zip $seed", name, entry.name)
                    assertNotNull("Zip $seed: Java can't read $name", javaContent)
                    assertArrayEquals("Zip $seed: $name", javaContent, content)
                }
            }
        }
        println("Damaged zips: $ZIPS, refused $refused, only Java refused $onlyJavaRefused, files read $readFiles")
        // Otherwise the damage is too heavy or too light to test anything.
        assertTrue(refused > ZIPS / 10 && readFiles > ZIPS / 10)
    }

    private companion object {
        const val ZIPS = 8_000

        /** More than any of the files has. Damage can make Java read far more. */
        const val MOST_BYTES = 10_000
        val LIKELY = listOf<Byte>(0, 1, 8, -1, 127, 0x50, 0x4b)
    }
}
