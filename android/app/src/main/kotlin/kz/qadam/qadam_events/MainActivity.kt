package kz.qadam.qadam_events

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.LocationManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qadam/location")
        .setMethodCallHandler { call, result ->
          if (call.method != "getCurrentCity") {
            result.notImplemented()
            return@setMethodCallHandler
          }
          val granted =
              ContextCompat.checkSelfPermission(
                  this,
                  Manifest.permission.ACCESS_COARSE_LOCATION,
              ) == PackageManager.PERMISSION_GRANTED ||
                  ContextCompat.checkSelfPermission(
                      this,
                      Manifest.permission.ACCESS_FINE_LOCATION,
                  ) == PackageManager.PERMISSION_GRANTED
          if (!granted) {
            result.error("denied", "Location permission not granted.", null)
            return@setMethodCallHandler
          }
          try {
            val manager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
            val location =
                manager.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
                    ?: manager.getLastKnownLocation(LocationManager.GPS_PROVIDER)
            if (location == null) {
              result.error("unavailable", "No cached location fix available.", null)
              return@setMethodCallHandler
            }
            @Suppress("DEPRECATION")
            val places = Geocoder(this, Locale.ENGLISH).getFromLocation(location.latitude, location.longitude, 1)
            val place = places?.firstOrNull()
            val city = place?.locality ?: place?.adminArea ?: ""
            val country = place?.countryCode ?: ""
            if (city.isEmpty()) {
              result.error("unavailable", "City could not be resolved.", null)
            } else {
              result.success(mapOf("city" to city, "country" to country))
            }
          } catch (e: Exception) {
            result.error("unavailable", e.message, null)
          }
        }
  }
}
