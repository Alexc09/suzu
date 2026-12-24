package dev.musicplayer.music_player.trim

/** What this thread allocates on the heap in [work], the smallest of a few rounds. By reflection: Android has no such class. */
internal fun allocatedBytes(work: () -> Unit): Long {
    val threads = Class.forName("java.lang.management.ManagementFactory").getMethod("getThreadMXBean").invoke(null)
    val allocated = Class.forName("com.sun.management.ThreadMXBean").getMethod("getThreadAllocatedBytes", Long::class.javaPrimitiveType)
    @Suppress("DEPRECATION")
    fun now() = allocated.invoke(threads, Thread.currentThread().id) as Long
    return (1..3).minOf {
        val before = now()
        work()
        now() - before
    }
}
