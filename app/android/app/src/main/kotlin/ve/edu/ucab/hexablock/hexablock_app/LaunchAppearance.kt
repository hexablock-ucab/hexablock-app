package ve.edu.ucab.hexablock.hexablock_app

import android.app.UiModeManager
import android.content.Context
import android.os.Build

/**
 * Tells Android 12 or later the theme of the app, which it keeps and uses for
 * the splash screen of the next start. Earlier versions follow the phone.
 */
class LaunchAppearance(private val context: Context) {
    fun follow(theme: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return
        }
        val modes = context.getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
        modes.setApplicationNightMode(
            when (theme) {
                "light" -> UiModeManager.MODE_NIGHT_NO
                "dark" -> UiModeManager.MODE_NIGHT_YES
                // For one app, this is how Android goes back to the phone's.
                else -> UiModeManager.MODE_NIGHT_AUTO
            },
        )
    }
}
