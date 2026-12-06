package dev.musicplayer.music_player.library

import android.net.Uri
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class MusicPlacePathTest {
    private fun tree(authority: String, documentId: String): Uri =
        Uri.parse("content://$authority/tree/" + Uri.encode(documentId))

    @Test
    fun phoneStorageFolderBecomesAMediaStoreRelativePath() {
        assertEquals("Podcasts/", MusicPlacePath.relativePathOf(tree(STORAGE, "primary:Podcasts")))
    }

    @Test
    fun nestedFolderKeepsItsWholePath() {
        assertEquals("Audio/Old CDs/", MusicPlacePath.relativePathOf(tree(STORAGE, "primary:Audio/Old CDs")))
    }

    @Test
    fun sdCardFolderGivesItsPathWithoutTheVolume() {
        assertEquals("Music/", MusicPlacePath.relativePathOf(tree(STORAGE, "1A2B-3C4D:Music")))
    }

    @Test
    fun aWholeVolumeIsRefused() {
        assertNull(MusicPlacePath.relativePathOf(tree(STORAGE, "primary:")))
    }

    @Test
    fun aCloudDriveFolderHasNoPath() {
        assertNull(MusicPlacePath.relativePathOf(tree("com.example.cloud.documents", "folder-4711")))
    }

    private companion object {
        const val STORAGE = "com.android.externalstorage.documents"
    }
}
