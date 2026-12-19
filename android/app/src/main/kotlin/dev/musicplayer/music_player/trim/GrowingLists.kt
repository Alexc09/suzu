package dev.musicplayer.music_player.trim

/** A growing list of plain ints: a song of hours has hundreds of thousands of packets or frames. */
internal class IntList {
    private var values = IntArray(FIRST_CAPACITY)
    var size = 0
        private set

    fun add(value: Int) {
        if (size == values.size) values = values.copyOf(size * 2)
        values[size++] = value
    }

    operator fun get(index: Int): Int = values[index]

    fun toArray(): IntArray = values.copyOf(size)
}

/** [IntList] for longs. */
internal class LongList {
    private var values = LongArray(FIRST_CAPACITY)
    private var size = 0

    fun add(value: Long) {
        if (size == values.size) values = values.copyOf(size * 2)
        values[size++] = value
    }

    fun toArray(): LongArray = values.copyOf(size)
}

private const val FIRST_CAPACITY = 1024
