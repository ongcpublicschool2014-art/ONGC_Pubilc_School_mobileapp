package `in`.fitschool.fit_transport_crew

import android.content.Context
import android.os.BatteryManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: local_auth (fingerprint app lock) needs it.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The phone's battery level with each position of the bus (phase 5,
        // lib/core/services/gps_service.dart): 0-100, or null.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "in.fitschool.crew/battery").setMethodCallHandler { call, result ->
            if (call.method == "level") {
                val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager?
                val v = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
                result.success(if (v in 0..100) v else null)
            } else {
                result.notImplemented()
            }
        }
    }
}
