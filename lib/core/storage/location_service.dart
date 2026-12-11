import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'location_lookup_result.dart';

class LocationService {
  const LocationService();

  static const _channel = MethodChannel('qadam/location');

  Future<LocationLookupResult> detectCurrentCity() async {
    if (kIsWeb || (!Platform.isIOS && !Platform.isAndroid)) {
      return const LocationLookupResult(
        status: LocationStatus.unavailable,
        message: 'Current location lookup requires iOS or Android.',
      );
    }

    try {
      final status = await Permission.locationWhenInUse.request();
      if (status.isPermanentlyDenied || status.isRestricted) {
        return const LocationLookupResult(
          status: LocationStatus.permanentlyDenied,
          message:
              'Location permission is disabled. Open Settings or select a city manually.',
        );
      }
      if (!status.isGranted && !status.isLimited) {
        return const LocationLookupResult(
          status: LocationStatus.denied,
          message:
              'Location permission denied. You can choose your city manually below.',
        );
      }

      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getCurrentCity',
      );
      final city = (raw?['city'] as String?)?.trim() ?? '';
      final country = (raw?['country'] as String?)?.trim() ?? '';
      if (city.isEmpty) {
        return const LocationLookupResult(
          status: LocationStatus.unavailable,
          message: 'Could not resolve your current city. Choose one manually.',
        );
      }
      return LocationLookupResult(
        status: LocationStatus.granted,
        city: city,
        country: country,
      );
    } on MissingPluginException {
      return const LocationLookupResult(
        status: LocationStatus.unavailable,
        message: 'Location service unavailable here. Choose a city manually.',
      );
    } on PlatformException catch (error) {
      if (error.code == 'denied') {
        return const LocationLookupResult(
          status: LocationStatus.denied,
          message:
              'Location access denied. Select a city manually to continue.',
        );
      }
      return LocationLookupResult(
        status: LocationStatus.unavailable,
        message: error.message ?? 'Could not determine your location.',
      );
    }
  }

  Future<bool> openSettings() => openAppSettings();
}
