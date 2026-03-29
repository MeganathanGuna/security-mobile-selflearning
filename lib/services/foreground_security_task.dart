import 'dart:isolate';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:math';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/security_profile.dart';

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(MyTaskHandler());
}

class MyTaskHandler extends TaskHandler {
  Timer? _timer;
  double _lastAccelVariance = 0.0;
  Position? _lastPosition;
  double _anomalyScore = 0.0;

  @override
  void onStart(DateTime timestamp, SendPort? sendPort) {
    print('[Guardian] Monitoring started — $timestamp');
    _startSensorAndLocationCheck(sendPort);
  }

  // This was missing — now implemented (can be empty if using Timer)
  @override
  void onRepeatEvent(DateTime timestamp, SendPort? sendPort) {
    // We use Timer instead of onRepeatEvent, so leave empty or log
    print('[Guardian] Repeat event at $timestamp (handled by Timer)');
  }

  @override
  void onDestroy(DateTime timestamp, SendPort? sendPort) {
    _timer?.cancel();
    print('[Guardian] Monitoring stopped — $timestamp');
  }

  Future<void> _startSensorAndLocationCheck(SendPort? sendPort) async {
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      try {
        print('[Check] Running — ${DateTime.now()}');

        // 1. Accelerometer check
        final accel = await accelerometerEvents.first.timeout(
          const Duration(seconds: 3),
          onTimeout: () => AccelerometerEvent(0, 0, 0),
        );
        final accelMag = sqrt(accel.x * accel.x + accel.y * accel.y + accel.z * accel.z);
        final variance = (accelMag - 9.8).abs();
        final varianceChange = (variance - _lastAccelVariance).abs();
        _lastAccelVariance = variance;

        _anomalyScore += varianceChange * 2.0;

        // 2. Location + geofence check
        Position? currentPos;
        try {
          currentPos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
          );
        } catch (e) {
          print('[Location] Error: $e');
        }

        if (currentPos != null) {
          if (_lastPosition != null) {
            final distance = Geolocator.distanceBetween(
              _lastPosition!.latitude,
              _lastPosition!.longitude,
              currentPos.latitude,
              currentPos.longitude,
            );

            final speed = currentPos.speed; // m/s

            // If moving faster than walking AND outside safe zones → anomaly
            if (speed > 2.0) {
              bool insideAnyZone = false;

              final profile = Hive.box<SecurityProfile>('security').get('user');
              for (var zone in profile?.safeZones ?? []) {
                final distToZone = Geolocator.distanceBetween(
                  currentPos.latitude,
                  currentPos.longitude,
                  zone.latitude,
                  zone.longitude,
                );
                if (distToZone <= zone.radiusMeters) {
                  insideAnyZone = true;
                  break;
                }
              }

              if (!insideAnyZone) {
                _anomalyScore += 3.0;
                print('[Check] Outside safe zones + moving → +3.0');
              }
            }
          }
          _lastPosition = currentPos;
        }

        print('[Check] Total anomaly score: $_anomalyScore');

        if (_anomalyScore >= 2.5 && sendPort != null) {
          print('[ANOMALY] Score: $_anomalyScore → triggering PIN');
          sendPort.send('ANOMALY:0.00:$_anomalyScore');
          _anomalyScore = 0.0; // reset
        } else {
          _anomalyScore = max(0.0, _anomalyScore - 0.5); // decay
        }
      } catch (e) {
        print('[Check] Error: $e');
      }
    });
  }
}