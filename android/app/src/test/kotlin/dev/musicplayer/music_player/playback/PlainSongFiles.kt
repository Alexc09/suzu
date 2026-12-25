package dev.musicplayer.music_player.playback

import android.content.ContentProvider
import android.content.ContentValues
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.system.Os
import android.system.StructStat
import java.io.File
import java.io.FileDescriptor
import java.io.FileInputStream
import java.io.FileNotFoundException
import java.nio.ByteBuffer
import java.util.concurrent.ConcurrentHashMap
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements

/** The phone's songs in tests that play them: [files], by their id in Android's MediaStore. */
class PlainSongFiles : ContentProvider() {
    override fun onCreate() = true

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val id = uri.lastPathSegment!!.toLong()
        opens.merge(id, 1, Int::plus)
        val file = files[id] ?: throw FileNotFoundException("No file with id $id")
        return ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun getType(uri: Uri) = "audio/mp4"
    override fun query(uri: Uri, projection: Array<String>?, selection: String?, args: Array<String>?, order: String?) = null
    override fun insert(uri: Uri, values: ContentValues?) = null
    override fun delete(uri: Uri, selection: String?, args: Array<String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<String>?) = 0

    companion object {
        val files = ConcurrentHashMap<Long, File>()

        /** How often each file was opened. */
        val opens = ConcurrentHashMap<Long, Int>()
    }
}

/** The real size of every open file; Robolectric's own says 0. */
@Implements(Os::class)
object OpenFileSizes {
    @Implementation
    @JvmStatic
    fun fstat(file: FileDescriptor): StructStat {
        val sizeBytes = FileInputStream(file).channel.size()
        return StructStat(0, 0, 0, 0, 0, 0, 0, sizeBytes, 0, 0, 0, 0, 0)
    }
}

/** An MP4 file with 16-bit mono samples as they are ("sowt"). */
internal object PlainMp4 {
    private const val SAMPLE_BYTES = 2

    fun silence(seconds: Int, rate: Int): ByteArray {
        val samples = seconds * rate
        val type = box("ftyp", "M4A ".toByteArray(), int(0))
        val soundAt = type.size + movie(samples, rate, 0).size + BOX_HEADER_BYTES
        return type + movie(samples, rate, soundAt) + box("mdat", ByteArray(samples * SAMPLE_BYTES))
    }

    private fun movie(samples: Int, rate: Int, soundAt: Int): ByteArray {
        val description = box(
            "sowt", ByteArray(6), short(1), ByteArray(8), short(1), short(8 * SAMPLE_BYTES), int(0), int(rate shl 16),
        )
        val table = box(
            "stbl",
            box("stsd", int(0), int(1), description),
            box("stts", int(0), int(1), int(samples), int(1)),
            box("stsc", int(0), int(1), int(1), int(samples), int(1)),
            box("stsz", int(0), int(SAMPLE_BYTES), int(samples)),
            box("stco", int(0), int(1), int(soundAt)),
        )
        val media = box(
            "mdia",
            box("mdhd", int(0), int(0), int(0), int(rate), int(samples), int(0)),
            box("hdlr", int(0), int(0), "soun".toByteArray(), ByteArray(13)),
            box("minf", box("smhd", int(0), int(0)), table),
        )
        val track = box("trak", box("tkhd", int(1), int(0), int(0), int(1), int(0), int(samples), ByteArray(60)), media)
        return box("moov", box("mvhd", int(0), int(0), int(0), int(rate), int(samples), ByteArray(80)), track)
    }

    private const val BOX_HEADER_BYTES = 8

    private fun box(name: String, vararg parts: ByteArray): ByteArray {
        val content = parts.fold(ByteArray(0), ByteArray::plus)
        return int(BOX_HEADER_BYTES + content.size) + name.toByteArray() + content
    }

    private fun int(value: Int): ByteArray = ByteBuffer.allocate(4).putInt(value).array()

    private fun short(value: Int): ByteArray = ByteBuffer.allocate(2).putShort(value.toShort()).array()
}
