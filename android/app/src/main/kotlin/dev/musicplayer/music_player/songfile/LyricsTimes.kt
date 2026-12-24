package dev.musicplayer.music_player.songfile

import kotlin.math.roundToLong

/**
 * [lyrics] for the same song played at [speed]: every time is divided by it. Knows the times that the
 * app's lyrics screen reads: `[mm:ss.xx]` at the start of a line, also several, word times
 * `<mm:ss.xx>` and `[offset:±ms]`; and `[h:mm:ss.xx]` besides. Text without a time, other tags such
 * as `[ar:Name]`, and a time that is part of the text stay as they are.
 */
fun lyricsAtSpeed(lyrics: String, speed: Double): String {
    require(speed > 0 && speed.isFinite()) { "Not a speed: $speed" }
    if (speed == 1.0) return lyrics
    return LINE.replace(lyrics) { lineAtSpeed(it.value, speed) }
}

private val LINE = Regex("""[^\r\n]+""")

// A text can begin with a byte order mark.
private val LEADING_BRACKET = Regex("""^([\s\uFEFF]*)\[([^\]\[]*)\]""")
private val WORD_TIME = Regex("""<([0-9:.]+)>""")
private val OFFSET = Regex("""(offset\s*:\s*)([+-]?)([0-9]{1,9})""", RegexOption.IGNORE_CASE)
private val FACT = Regex("""[A-Za-z#][A-Za-z0-9_#-]*\s*:.*""")

/** `mm:ss`, `mm:ss.x` to `mm:ss.xxx`, also with a colon before the fraction. */
private val TIME = Regex("""([0-9]{1,3}):([0-9]{1,2})(?:([.:])([0-9]{1,3}))?""")

/** Only with a point: `1:02:03` is one minute, two seconds and a fraction, as in [TIME]. */
private val TIME_WITH_HOURS = Regex("""([0-9]{1,2}):([0-9]{1,2}):([0-9]{1,2})\.([0-9]{1,3})""")

private const val MS_PER_SECOND = 1000L
private const val SECONDS_PER_MINUTE = 60L
private const val MINUTES_PER_HOUR = 60L
private const val MS_DIGITS = 3

/** Whole seconds or tenths would put a line up to half a second off after the division. */
private const val MIN_FRACTION_DIGITS = 2

private fun lineAtSpeed(line: String, speed: Double): String {
    val changed = StringBuilder()
    var rest = line
    var isTimed = false
    while (true) {
        val bracket = LEADING_BRACKET.find(rest) ?: break
        val (space, content) = bracket.destructured
        val time = timeAtSpeed(content.trim(), speed)
        // After a time, a bracket such as [x:y] is part of the text.
        val newContent = time ?: (if (isTimed) null else factAtSpeed(content, speed)) ?: break
        changed.append(space).append('[').append(newContent).append(']')
        isTimed = isTimed || time != null
        rest = rest.substring(bracket.range.last + 1)
    }
    val hasWordTimes = isTimed || WORD_TIME.matchesAt(rest, rest.length - rest.trimStart().length)
    if (hasWordTimes) {
        rest = WORD_TIME.replace(rest) { word -> timeAtSpeed(word.groupValues[1], speed)?.let { "<$it>" } ?: word.value }
    }
    return changed.append(rest).toString()
}

/** A tag such as `ar:Name`; null for text in brackets, such as "Chorus". Only an offset is a time. */
private fun factAtSpeed(content: String, speed: Double): String? {
    if (!FACT.matches(content.trim())) return null
    val (name, sign, offsetMs) = OFFSET.matchEntire(content.trim())?.destructured ?: return content
    return name + sign + (offsetMs.toLong() / speed).roundToLong()
}

private fun timeAtSpeed(time: String, speed: Double): String? {
    TIME.matchEntire(time)?.let {
        val (minutes, seconds, separator, fraction) = it.destructured
        return dividedTime(0, minutes, seconds, fraction, speed, hasHours = false, separator.ifEmpty { "." })
    }
    val (hours, minutes, seconds, fraction) = TIME_WITH_HOURS.matchEntire(time)?.destructured ?: return null
    if (minutes.toLong() >= MINUTES_PER_HOUR) return null
    return dividedTime(hours.toLong(), minutes, seconds, fraction, speed, hasHours = true, ".")
}

private fun dividedTime(
    hours: Long,
    minutes: String,
    seconds: String,
    fraction: String,
    speed: Double,
    hasHours: Boolean,
    separator: String,
): String? {
    if (seconds.toLong() >= SECONDS_PER_MINUTE) return null
    val wholeSeconds = (hours * MINUTES_PER_HOUR + minutes.toLong()) * SECONDS_PER_MINUTE + seconds.toLong()
    // "5" is tenths, "05" hundredths, "005" thousandths of a second.
    val timeMs = wholeSeconds * MS_PER_SECOND + fraction.padEnd(MS_DIGITS, '0').toLong()
    val digits = maxOf(fraction.length, MIN_FRACTION_DIGITS)
    val unitsPerSecond = if (digits == MS_DIGITS) MS_PER_SECOND else MS_PER_SECOND / 10
    // Rounded as a whole, so that 59.999 becomes 1:00.00 and not 0:60.00.
    val units = (timeMs * unitsPerSecond / (speed * MS_PER_SECOND)).roundToLong()
    val newSeconds = units / unitsPerSecond
    val newMinutes = newSeconds / SECONDS_PER_MINUTE
    val clock = if (hasHours) {
        "${newMinutes / MINUTES_PER_HOUR}:${twoDigits(newMinutes % MINUTES_PER_HOUR)}"
    } else {
        twoDigits(newMinutes)
    }
    val newFraction = (units % unitsPerSecond).toString().padStart(digits, '0')
    return "$clock:${twoDigits(newSeconds % SECONDS_PER_MINUTE)}$separator$newFraction"
}

private fun twoDigits(value: Long) = value.toString().padStart(2, '0')
