package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.tageditor.CoverPicture
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Test

class SongFileTagRulesTest {
    private val sameSound = SoundChange(speed = 1.0, isPitchChanged = false)
    private val faster = SoundChange(speed = 1.25, isPitchChanged = false)

    private fun textsFor(source: Map<String, List<String>>, change: SoundChange = sameSound) =
        SongFileTagRules.textsFor(source, "New name", change)

    private fun keysKept(keys: List<String>, change: SoundChange = sameSound) =
        textsFor(keys.associateWith { listOf("1") }, change).keys - "TITLE"

    @Test
    fun copiesEverythingElseAndTakesTheFileNameAsTitle() {
        val source = mapOf("TITLE" to listOf("Old"), "ARTIST" to listOf("Ann", "Bob"), "MY OWN TAG" to listOf("x"))
        assertEquals(source + ("TITLE" to listOf("New name")), textsFor(source))
    }

    @Test
    fun aSongWithoutTagsGetsATitle() = assertEquals(mapOf("TITLE" to listOf("New name")), textsFor(emptyMap()))

    @Test
    fun leavesOutWhatIsAboutTheOldRecording() {
        val keys = listOf(
            "REPLAYGAIN_TRACK_GAIN", "replaygain_album_peak", "REPLAYGAIN_REFERENCE_LOUDNESS",
            "R128_TRACK_GAIN", "r128_album_gain", "iTunNORM", "ITUNSMPB", "COMMENT:ITUNNORM", "Comment:iTunSMPB",
            "ENCODER", "encoder", "EncoderSettings", "ENCODER SETTINGS", "ENCODING", "LENGTH",
            "ACOUSTID_ID", "Acoustid Id", "ACOUSTID FINGERPRINT", "MUSICBRAINZ_TRACKID", "MusicBrainz Track Id",
            "MUSICBRAINZ_RELEASETRACKID", "TITLESORT",
            "isrc", "----:com.apple.iTunes:iTunNORM", "----:com.apple.iTunes:replaygain_track_gain",
        )
        assertEquals(emptySet<String>(), keysKept(keys))
    }

    @Test
    fun keepsKeysThatOnlyLookLikeThose() {
        val keys = listOf("ENCODEDBY", "MUSICBRAINZ_ALBUMID", "COMMENT", "COMMENT:MOOD", "ARTISTSORT", "KEYWORDS")
        assertEquals(keys.toSet(), keysKept(keys, SoundChange(1.25, isPitchChanged = true)))
    }

    @Test
    fun theTempoGoesOnlyWithAnotherSpeed() {
        assertEquals(setOf("BPM"), keysKept(listOf("BPM"), SoundChange(1.0, isPitchChanged = true)))
        assertEquals(emptySet<String>(), keysKept(listOf("BPM", "bpm"), faster))
    }

    @Test
    fun theMusicalKeyGoesOnlyWithAnotherPitch() {
        assertEquals(setOf("INITIALKEY", "KEY"), keysKept(listOf("INITIALKEY", "KEY"), faster))
        assertEquals(emptySet<String>(), keysKept(listOf("InitialKey", "key"), SoundChange(1.0, isPitchChanged = true)))
    }

    @Test
    fun everyKindOfLyricsFollowsTheSpeed() {
        for (key in listOf("LYRICS", "LYRICS:ENG", "UNSYNCEDLYRICS", "SyncedLyrics")) {
            assertEquals(listOf("[00:08.00]a", "plain"), textsFor(mapOf(key to listOf("[00:10.00]a", "plain")), faster)[key])
        }
        assertEquals(listOf("[00:10.00]a"), textsFor(mapOf("COMMENT" to listOf("[00:10.00]a")), faster)["COMMENT"])
    }

    @Test
    fun picturesOfAnM4aGetTheirKindAndTypeInOtherFiles() {
        val jpeg = CoverPicture(byteArrayOf(-1, -40, -1, 0), "image/", pictureType = "")
        val png = CoverPicture(byteArrayOf(-119, 80, 78, 71, 0), "image/png", pictureType = "")
        val (first, second) = SongFileTagRules.picturesFor("a.flac", listOf(jpeg, png))
        assertEquals("image/jpeg" to "Front Cover", first.mimeType to first.pictureType)
        assertEquals("image/png" to "", second.mimeType to second.pictureType)
        assertSame(jpeg.data, first.data)
        assertEquals("", SongFileTagRules.picturesFor("a.m4a", listOf(jpeg)).single().pictureType)
    }

    @Test
    fun otherPicturesKeepWhatTheySayExceptADescriptionThatWouldBeGarbled() {
        val back = CoverPicture(byteArrayOf(1), "image/webp", "Back Cover", "made up")
        val leaflet = CoverPicture(byteArrayOf(2), "image/png", "Leaflet Page", "Hülle")
        val (first, second) = SongFileTagRules.picturesFor("a.mp3", listOf(back, leaflet))
        assertEquals(listOf("image/webp", "Back Cover", "made up"), listOf(first.mimeType, first.pictureType, first.description))
        assertEquals("" to "Leaflet Page", second.description to second.pictureType)
    }
}
