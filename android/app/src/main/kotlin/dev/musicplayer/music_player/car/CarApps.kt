package dev.musicplayer.music_player.car

import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import java.security.MessageDigest

/**
 * Whether an app with the name of a car's app really is one. Media3 knows them by their package names only, and an
 * app that the user installs from anywhere can have such a name where the real one is missing. A car's app may read
 * the whole library.
 */
class CarApps(private val packages: PackageManager) {

    /**
     * Whether the app that calls with [uid] is the car's app [packageName]. [isNameVerified]: Media3 has checked that
     * the name is the caller's own; up to Android 12 it can't for a call through Android's own media session.
     */
    fun isReal(packageName: String, uid: Int, isNameVerified: Boolean): Boolean =
        (isNameVerified || packageName in packages.getPackagesForUid(uid).orEmpty()) && isMadeForCars(packageName)

    private fun isMadeForCars(packageName: String): Boolean = when {
        packageName == ANDROID_AUTO -> isPartOfAndroid(packageName) || isSignedByAndroidAuto(packageName)
        // The media centre of a car that runs Android. No phone has it.
        else -> packages.hasSystemFeature(PackageManager.FEATURE_AUTOMOTIVE)
    }

    /** Came with the phone, updated since or not. */
    private fun isPartOfAndroid(packageName: String): Boolean = try {
        packages.getApplicationInfo(packageName, 0).flags and ApplicationInfo.FLAG_SYSTEM != 0
    } catch (e: PackageManager.NameNotFoundException) {
        Log.w(TAG, "$packageName is not installed, or not visible", e)
        false
    }

    /** Older phones have it from the Play Store. */
    private fun isSignedByAndroidAuto(packageName: String): Boolean = certificatesOf(packageName).any { certificate ->
        MessageDigest.getInstance("SHA-256").digest(certificate).joinToString("") { "%02x".format(it) } in ANDROID_AUTO_KEYS
    }

    private fun certificatesOf(packageName: String): List<ByteArray> = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signing = packages.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES).signingInfo
            signing?.apkContentsSigners.orEmpty().map { it.toByteArray() }
        } else {
            @Suppress("DEPRECATION", "PackageManagerGetSignatures") // All that Android 8.1 and older have.
            packages.getPackageInfo(packageName, PackageManager.GET_SIGNATURES).signatures.orEmpty().map { it.toByteArray() }
        }
    } catch (e: PackageManager.NameNotFoundException) {
        emptyList()
    }

    private companion object {
        const val TAG = "CarApps"
        const val ANDROID_AUTO = "com.google.android.projection.gearhead"

        /** SHA-256 of Android Auto's release certificates, from Google's sample player (android/uamp, allowed_media_browser_callers.xml). */
        val ANDROID_AUTO_KEYS = setOf(
            "fdb00c43dbde8b51cb312aa81d3b5fa17713adb94b28f598d77f8eb89daceedf",
            "1ca8dcc0bed3cbd872d2cb791200c0292ca9975768a82d676b8b424fb65b5295",
        )
    }
}
