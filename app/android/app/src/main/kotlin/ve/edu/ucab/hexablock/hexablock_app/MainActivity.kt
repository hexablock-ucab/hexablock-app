package ve.edu.ucab.hexablock.hexablock_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val vibrator = GameVibrator(applicationContext)
        val appearance = LaunchAppearance(applicationContext)
        MethodChannel(messenger, "hexablock/vibrator").setMethodCallHandler { call, result ->
            vibrator.vibrate(call.arguments as String)
            result.success(null)
        }
        MethodChannel(messenger, "hexablock/appearance").setMethodCallHandler { call, result ->
            appearance.follow(call.arguments as String)
            result.success(null)
        }
    }
}
