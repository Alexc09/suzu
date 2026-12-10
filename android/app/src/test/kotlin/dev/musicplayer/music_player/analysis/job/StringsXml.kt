package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.R
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.w3c.dom.Element

/** [NotificationWords] as strings.xml has them, filled in, without Android. English plurals: "one" for 1. */
object StringsXml {
    private val resources by lazy {
        DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(File("src/main/res/values/strings.xml")).documentElement
    }

    fun textOf(words: NotificationWords?): String? {
        if (words == null) return null
        val values = words.values.map { if (it is NotificationWords) textOf(it)!! else it }.toTypedArray()
        val count = words.pluralCount
        val template = if (count == null) {
            elementNamed("string", nameOf(R.string::class.java, words.id)).textContent
        } else {
            val plural = elementNamed("plurals", nameOf(R.plurals::class.java, words.id))
            val items = plural.getElementsByTagName("item").let { list -> (0 until list.length).map { list.item(it) as Element } }
            items.first { it.getAttribute("quantity") == if (count == 1) "one" else "other" }.textContent
        }
        return template.format(*values)
    }

    private fun nameOf(type: Class<*>, id: Int): String = type.fields.first { it.getInt(null) == id }.name

    private fun elementNamed(tag: String, name: String): Element {
        val list = resources.getElementsByTagName(tag)
        return (0 until list.length).map { list.item(it) as Element }.first { it.getAttribute("name") == name }
    }
}
