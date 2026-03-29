import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/security_profile.dart';
import 'dart:math';

class BehaviourService {
  static Future<double> getAnomalyScore() async {
    final box = Hive.box<SecurityProfile>('security');
    final profile = box.get('user')!;

    final hour = DateTime.now().hour.toDouble();
    final accel = await _getAccelVariance();

    // Try to get location, but don't crash if denied
    double distance = 0.0;
    try {
      distance = await _getDistanceFromHome();
    } catch (e) {
      // Permission denied or service off → use 0 (fallback)
      print('Location access failed: $e');
    }

    final features = [hour, accel, distance];

    // Update stats (self-learning) – only if we have valid data
    profile.samples++;
    for (int i = 0; i < 3; i++) {
      final oldMean = profile.behaviourMean[i];
      profile.behaviourMean[i] =
          oldMean + (features[i] - oldMean) / profile.samples;

      final oldVariance = profile.behaviourStd[i] * profile.behaviourStd[i];
      final newVariance = oldVariance +
          (features[i] - oldMean) * (features[i] - profile.behaviourMean[i]);
      profile.behaviourStd[i] = sqrt(newVariance / profile.samples);
    }
    await profile.save();

    // Z-score average
    double score = 0.0;
    int validFeatures = 0;
    for (int i = 0; i < 3; i++) {
      if (profile.behaviourStd[i] > 0) {
        score += ((features[i] - profile.behaviourMean[i]) /
                profile.behaviourStd[i])
            .abs();
        validFeatures++;
      }
    }
    return validFeatures > 0 ? score / validFeatures : 0.0;
  }

  static Future<double> _getAccelVariance() async {
    final accel = await accelerometerEvents.first;
    return (accel.x * accel.x + accel.y * accel.y + accel.z * accel.z) / 3;
  }

  static Future<double> _getDistanceFromHome() async {
    // First: Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    // Check permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // User permanently denied → guide them to settings (you can add a dialog later)
      return Future.error('Location permissions are permanently denied, open app settings to change this.');
    }

    // Now safe to get position
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.low, // low to save battery
    );

    // For now: dummy home at (0,0) → in real app, save first location as "home"
    const homeLat = 0.0;
    const homeLon = 0.0;

    // Simple distance (in km, approximate)
    const double earthRadius = 6371.0;
    double dLat = (pos.latitude - homeLat) * (pi / 180);
    double dLon = (pos.longitude - homeLon) * (pi / 180);
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(homeLat * (pi / 180)) *
            cos(pos.latitude * (pi / 180)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }
}