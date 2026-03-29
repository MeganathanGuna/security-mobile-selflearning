import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'models/security_profile.dart';
import 'screens/auth_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Hive setup
  await Hive.initFlutter();

  // Register BOTH adapters (SecurityProfile + SafeZone)
  Hive.registerAdapter(SecurityProfileAdapter());
  Hive.registerAdapter(SafeZoneAdapter()); // ← this was missing → fixed the "unknown type: SafeZone" error

  // Open box
  final box = await Hive.openBox<SecurityProfile>('security');

  // One-time clear for schema changes / new types (SafeZone)
  // → Keep this block for the first run after adding SafeZone
  // → Then comment out or remove it to preserve data
  if (box.isNotEmpty) {
    print("Found old Hive data → clearing box to apply new SafeZone type");
    await box.clear();
    print("Hive box 'security' cleared successfully");
  } else {
    print("Hive box is empty → no need to clear");
  }

  // 2. Request all needed permissions early
  await [
    Permission.camera,                    // for face detection
    Permission.notification,              // for foreground service notification
    Permission.location,                  // for geofencing (background)
    Permission.locationWhenInUse,         // for foreground location
    Permission.sensors,                   // accelerometer (optional but good)
  ].request();

  // 3. Initialize foreground task (must be before start/stop service)
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'guardian_channel',
      channelName: 'Adaptive Guardian',
      channelDescription: 'AI security monitoring active',
      channelImportance: NotificationChannelImportance.LOW,
      priority: NotificationPriority.LOW,
      iconData: const NotificationIconData(
        resType: ResourceType.mipmap,
        resPrefix: ResourcePrefix.ic,
        name: 'launcher',
      ),
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: true,
      playSound: false,
    ),
    foregroundTaskOptions: const ForegroundTaskOptions(
      interval: 30000,           // 30 seconds repeat
      isOnceEvent: false,
      autoRunOnBoot: false,
      allowWakeLock: true,
      allowWifiLock: false,
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Adaptive Guardian',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const AuthScreen(),
    );
  }
}