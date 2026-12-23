package dev.musicplayer.music_player.library

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color

/** This picture without see-through parts: JPEG has none, and would make them black. */
fun Bitmap.onWhite(): Bitmap {
    if (!hasAlpha()) return this
    return Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also {
        it.eraseColor(Color.WHITE)
        Canvas(it).drawBitmap(this, 0f, 0f, null)
        it.setHasAlpha(false)
    }
}
