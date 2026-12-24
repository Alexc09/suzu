package dev.musicplayer.music_player.songfile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class LyricsTimesTest {
    private fun check(expected: String, lyrics: String, speed: Double) = assertEquals(expected, lyricsAtSpeed(lyrics, speed))

    @Test
    fun dividesALineTime() = check("[00:48.00]Hello", "[01:00.00]Hello", 1.25)

    @Test
    fun slowerMakesTimesLater() = check("[02:00.50]Hello", "[01:00.25]Hello", 0.5)

    @Test
    fun dividesSeveralTimesInOneLine() = check("[00:05.00] [00:10.00]La la", "[00:10.00] [00:20.00]La la", 2.0)

    @Test
    fun dividesWordTimes() = check(
        "[00:05.00]<00:05.00>Made <00:05.50>up<00:06.00>",
        "[00:10.00]<00:10.00>Made <00:11.00>up<00:12.00>",
        2.0,
    )

    @Test
    fun dividesWordTimesOfALineWithoutALineTime() = check("<00:05.00>Made", "<00:10.00>Made", 2.0)

    @Test
    fun dividesTheOffsetAndKeepsItsSign() {
        check("[offset:+200]\n[00:08.00]a", "[offset:+250]\n[00:10.00]a", 1.25)
        check("[Offset: -200]", "[Offset: -250]", 1.25)
        check("[offset:200]", "[offset:250]", 1.25)
    }

    @Test
    fun timesOverAnHourKeepTheirForm() {
        check("[60:00.00]a", "[75:00.00]a", 1.25)
        check("[150:00.00]a", "[75:00.00]a", 0.5)
        check("[1:00:00.00]a", "[1:15:00.00]a", 1.25)
        check("[0:37:30.00]a", "[1:15:00.00]a", 2.0)
    }

    @Test
    fun keepsThePrecisionButNeverLessThanHundredths() {
        check("[00:08.001]a", "[00:10.001]a", 1.25)
        check("[00:08.80]a", "[00:11]a", 1.25)
        check("[00:08.40]a", "[00:10.5]a", 1.25)
        check("[00:08:40]a", "[00:10:50]a", 1.25)
    }

    @Test
    fun roundsUpIntoTheNextMinute() = check("[01:00.00]a", "[01:59.99]a", 2.0)

    @Test
    fun untimedTextStaysAsItIs() {
        val lyrics = "[ar:Made Up]\r\n[Chorus]\r\nMeet me at [12:30] or <12:30>\r\n\r\n[00:75.00]no such time\n"
        check(lyrics, lyrics, 1.25)
    }

    @Test
    fun aTimeInTheTextOfATimedLineStays() = check("[00:08.00]Meet me at [12:30]", "[00:10.00]Meet me at [12:30]", 1.25)

    @Test
    fun keepsLineEndsAndAByteOrderMark() =
        check("\uFEFF[00:05.00]a\r\n\r\n[00:10.00]b\r[00:15.00]c\n", "\uFEFF[00:10.00]a\r\n\r\n[00:20.00]b\r[00:30.00]c\n", 2.0)

    @Test
    fun theSameSpeedChangesNothing() = check("[00:01]a", "[00:01]a", 1.0)

    @Test
    fun refusesASpeedThatIsNone() {
        for (speed in listOf(0.0, -1.0, Double.NaN, Double.POSITIVE_INFINITY)) {
            assertThrows(IllegalArgumentException::class.java) { lyricsAtSpeed("[00:01]a", speed) }
        }
    }
}
