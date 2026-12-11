import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CLLocationManagerDelegate {
  private var locationManager: CLLocationManager?
  private var pendingResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "qadam/location",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "getCurrentCity" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.resolveCurrentCity(result: result)
    }
  }

  private func resolveCurrentCity(result: @escaping FlutterResult) {
    if pendingResult != nil {
      result(FlutterError(code: "busy", message: "Location request already active.", details: nil))
      return
    }
    let manager = CLLocationManager()
    let status = manager.authorizationStatus
    guard status == .authorizedWhenInUse || status == .authorizedAlways else {
      result(FlutterError(code: "denied", message: "Location permission not granted.", details: nil))
      return
    }
    pendingResult = result
    manager.desiredAccuracy = kCLLocationAccuracyKilometer
    manager.delegate = self
    locationManager = manager
    manager.requestLocation()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let location = locations.first else {
      finishLocation(errorCode: "unavailable", message: "No location fix available.")
      return
    }
    CLGeocoder().reverseGeocodeLocation(location) { [weak self] placemarks, _ in
      guard let self else { return }
      let place = placemarks?.first
      let city = place?.locality ?? place?.administrativeArea ?? ""
      let country = place?.isoCountryCode ?? ""
      if city.isEmpty {
        self.finishLocation(errorCode: "unavailable", message: "City could not be resolved.")
      } else {
        self.pendingResult?(["city": city, "country": country])
        self.pendingResult = nil
        self.locationManager = nil
      }
    }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    finishLocation(errorCode: "unavailable", message: error.localizedDescription)
  }

  private func finishLocation(errorCode: String, message: String) {
    pendingResult?(FlutterError(code: errorCode, message: message, details: nil))
    pendingResult = nil
    locationManager = nil
  }
}
