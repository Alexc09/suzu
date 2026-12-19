package dev.musicplayer.music_player.trim

/** A CRC that takes its bytes highest bit first and starts at 0, as FLAC and Ogg use. */
internal class HighBitFirstCrc(private val bits: Int, polynomial: Int) {
    private val mask = if (bits == Int.SIZE_BITS) -1 else (1 shl bits) - 1
    private val table = IntArray(256) { byte ->
        var crc = byte shl (bits - 8)
        repeat(8) {
            val isHighBitSet = (crc ushr (bits - 1)) and 1 != 0
            crc = if (isHighBitSet) (crc shl 1) xor polynomial else crc shl 1
        }
        crc and mask
    }

    fun add(crc: Int, byte: Byte): Int =
        ((crc shl 8) xor table[((crc ushr (bits - 8)) xor byte.toInt()) and 0xFF]) and mask

    fun of(bytes: ByteArray, from: Int = 0, to: Int = bytes.size): Int {
        var crc = 0
        for (i in from until to) crc = add(crc, bytes[i])
        return crc
    }

    companion object {
        /** The last byte of a FLAC frame's header. */
        val FLAC_HEADER = HighBitFirstCrc(8, 0x07)

        /** The last two bytes of a FLAC frame. */
        val FLAC_FRAME = HighBitFirstCrc(16, 0x8005)

        /** Over a whole Ogg page, with the checksum field itself as 0. */
        val OGG_PAGE = HighBitFirstCrc(32, 0x04C11DB7)
    }
}
