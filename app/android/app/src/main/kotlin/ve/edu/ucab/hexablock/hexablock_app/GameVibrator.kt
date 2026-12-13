package ve.edu.ucab.hexablock.hexablock_app

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator

/**
 * The vibrations of the game. They count as those of media, not of touching
 * the screen, so the touch vibration setting of the phone does not silence
 * them; the app has its own switch.
 */
class GameVibrator(context: Context) {
    @Suppress("DEPRECATION")
    private val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator

    fun vibrate(strength: String) {
        // Shorter than 20 ms many motors do not move.
        val (milliseconds, amplitude) = when (strength) {
            "selection" -> 20L to 80
            "light" -> 30L to 130
            "medium" -> 40L to 190
            else -> 60L to 255
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            vibrator.vibrate(milliseconds)
            return
        }
        val effect = VibrationEffect.createOneShot(milliseconds, amplitude)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(
                effect,
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build(),
            )
        }
    }
}
