package dev.musicplayer.music_player.bridge

import android.app.Activity
import dev.musicplayer.music_player.tageditor.CoverPicker
import dev.musicplayer.music_player.tageditor.CoverPicture
import org.junit.Assert.assertFalse
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/** The cover pictures that cross the bridge, and the activity request code the picker uses. */
@RunWith(RobolectricTestRunner::class)
class TagEditorPicturesTest {
    @Test
    fun aPictureKeepsEveryFieldOnTheWayThroughTheBridgeAndBack() {
        val cover = CoverPicture(byteArrayOf(1, 2, 3, -1), "image/png", "Back Cover", "the back")

        val over = filePictureOf(cover)
        assertEquals("image/png", over.mimeType)
        assertEquals("Back Cover", over.pictureType)
        assertEquals("the back", over.description)

        assertTrue(coverPictureOf(over).sameAs(cover))
    }

    @Test
    fun theCoverPickerTakesOnlyItsOwnActivityResult() {
        val picker = CoverPicker(Robolectric.buildActivity(Activity::class.java).get())

        assertTrue(picker.onActivityResult(4106, Activity.RESULT_CANCELED, null))
        // Another picker's code (the tag write request, 4104) is left for MainActivity to pass on.
        assertFalse(picker.onActivityResult(4104, Activity.RESULT_OK, null))
    }
}
