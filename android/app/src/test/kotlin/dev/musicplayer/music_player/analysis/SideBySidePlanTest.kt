package dev.musicplayer.music_player.analysis

import java.io.File
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class SideBySidePlanTest {
    private val settings = SideBySideSettings(decoders = 3, sectionSeconds = 10)

    private fun plan(
        seconds: Long? = 240,
        rate: Int? = 44_100,
        channels: Int? = 2,
        settings: SideBySideSettings = this.settings,
        instances: Int = 32,
        mime: String = "audio/mp4a-latm",
    ) = SideBySidePlan.of(settings, TrackFacts(mime, seconds?.times(1_000_000), rate, channels)) { instances }

    @Test
    fun anOrdinarySongIsReadInTheSectionsOfTheSettings() {
        val plan = plan()!!
        assertEquals(3, plan.decoders)
        assertEquals(10_000_000L, plan.sectionUs)
        assertEquals(240_000_000L, plan.durationUs)
    }

    @Test
    fun aHighSampleRateMakesSectionsShorter() {
        assertEquals(1_000_000L * 1_000_000L / 144_000, plan(rate = 48_000, channels = 3)!!.sectionUs)
        assertNull("4 MB would hold too little", plan(rate = 96_000))
    }

    @Test
    fun aShortSongOrOneOfUnknownLengthIsReadFromStartToEnd() {
        assertNull(plan(seconds = 19))
        assertNull(plan(seconds = null))
        assertNull(plan(rate = null))
        assertNull(plan(channels = null))
        assertNull(plan(settings = SideBySideSettings(decoders = 1)))
    }

    @Test
    fun onlyTypesWithManySmallPacketsAreSplit() {
        for (mime in listOf("audio/mp4a-latm", "audio/opus", "audio/vorbis")) assertEquals(3, plan(mime = mime)!!.decoders)
        for (mime in listOf("audio/flac", "audio/raw", "audio/mpeg", "audio/alac")) assertNull(plan(mime = mime))
    }

    @Test
    fun thePlayerKeepsTwoDecoders() {
        assertEquals(2, plan(instances = 4)!!.decoders)
        assertNull(plan(instances = 3))
    }

    @Test
    fun theAppsTuningFileHasTheDefaults() {
        val text = File("../../assets/config/tuning.json").readText()
        val analysis = JSONObject(text).getJSONObject("analysis")
        assertEquals(SideBySideSettings(), SideBySideSettings.parse(text))
        assertEquals(SideBySideSettings(), SideBySideSettings(analysis.getInt("decoders"), analysis.getInt("sectionSeconds")))
    }

    @Test
    fun aWrongNumberGivesItsDefault() {
        assertEquals(SideBySideSettings(2, 10), SideBySideSettings.parse("""{"analysis": {"decoders": 2, "sectionSeconds": 0}}"""))
        assertEquals(SideBySideSettings(), SideBySideSettings.parse("""{"analysis": {"decoders": 99, "sectionSeconds": "x"}}"""))
        assertEquals(SideBySideSettings(), SideBySideSettings.parse("not json"))
    }
}
