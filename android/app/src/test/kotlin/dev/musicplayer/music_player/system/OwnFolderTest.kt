package dev.musicplayer.music_player.system

import android.system.ErrnoException
import android.system.OsConstants
import dev.musicplayer.music_player.bridge.PHONE_FULL_CODE
import dev.musicplayer.music_player.bridge.phoneFullCodeOr
import java.io.File
import java.io.IOException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class OwnFolderTest {
    @get:Rule
    val temporary = TemporaryFolder()

    @Test
    fun `a missing folder is made with its parents, and one that is there stays`() {
        val folder = File(temporary.root, "a/b")
        folder.makeOwnFolder()
        File(folder, "kept").writeText("x")
        folder.makeOwnFolder()
        assertTrue(File(folder, "kept").exists())
    }

    @Test
    fun `a file in its place is an error`() {
        assertThrows(IOException::class.java) { temporary.newFile("a").makeOwnFolder() }
    }

    @Test
    fun `a full phone is told as one`() {
        val locked = temporary.newFolder("locked").apply { setWritable(false) }
        try {
            val error = assertThrows(IOException::class.java) { File(locked, "a/b").makeOwnFolder { throw ErrnoException("mkdir", OsConstants.ENOSPC) } }
            assertEquals(PHONE_FULL_CODE, phoneFullCodeOr("other", error))
        } finally {
            locked.setWritable(true)
        }
    }
}
