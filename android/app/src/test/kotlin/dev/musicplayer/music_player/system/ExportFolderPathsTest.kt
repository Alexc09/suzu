package dev.musicplayer.music_player.system

import dev.musicplayer.music_player.system.ExportFolderPaths.EXTERNAL_STORAGE_AUTHORITY
import dev.musicplayer.music_player.system.ExportFolderPaths.Location
import org.junit.Assert.assertEquals
import org.junit.Test

class ExportFolderPathsTest {
    @Test
    fun initialDocumentIdIsOnPhoneStorageWithoutOuterSlashes() {
        assertEquals("primary:Music/Exports", ExportFolderPaths.initialDocumentId("/Music/Exports/"))
        assertEquals("primary:Music", ExportFolderPaths.initialDocumentId("Music"))
        assertEquals("primary:", ExportFolderPaths.initialDocumentId(""))
    }

    @Test
    fun phoneStorageTreeGivesVolumeAndPath() {
        assertEquals(
            Location("primary", "Music/Exports"),
            ExportFolderPaths.locationOf(EXTERNAL_STORAGE_AUTHORITY, "primary:Music/Exports"),
        )
    }

    @Test
    fun sdCardTreeGivesItsVolume() {
        assertEquals(
            Location("1A2B-3C4D", "Playlists"),
            ExportFolderPaths.locationOf(EXTERNAL_STORAGE_AUTHORITY, "1A2B-3C4D:Playlists"),
        )
    }

    @Test
    fun volumeRootHasAnEmptyPath() {
        assertEquals(Location("primary", ""), ExportFolderPaths.locationOf(EXTERNAL_STORAGE_AUTHORITY, "primary:"))
    }

    @Test
    fun otherProvidersHaveNoPath() {
        val none = Location(null, null)
        assertEquals(none, ExportFolderPaths.locationOf("com.android.providers.downloads.documents", "msf:24"))
        assertEquals(none, ExportFolderPaths.locationOf("com.google.android.apps.docs.storage", "acc=1;doc=2"))
        assertEquals(none, ExportFolderPaths.locationOf(EXTERNAL_STORAGE_AUTHORITY, "no-separator"))
        assertEquals(none, ExportFolderPaths.locationOf(null, "primary:Music"))
    }

    @Test
    fun fallbackLabelIsTheLastFolderThenTheVolumeThenTheId() {
        assertEquals("Exports", ExportFolderPaths.fallbackLabel(Location("primary", "Music/Exports"), "primary:Music/Exports"))
        assertEquals("primary", ExportFolderPaths.fallbackLabel(Location("primary", ""), "primary:"))
        assertEquals("msf:24", ExportFolderPaths.fallbackLabel(Location(null, null), "msf:24"))
    }
}
