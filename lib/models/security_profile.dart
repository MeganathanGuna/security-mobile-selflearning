import 'package:hive/hive.dart';

part 'security_profile.g.dart';

@HiveType(typeId: 0)
class SecurityProfile extends HiveObject {
  @HiveField(0)
  final List<double> faceEmbedding;

  @HiveField(1)
  List<double> behaviourMean = const [0.0, 0.0, 0.0];

  @HiveField(2)
  List<double> behaviourStd = const [1.0, 1.0, 1.0];

  @HiveField(3)
  int samples = 0;

  @HiveField(4)
  List<SafeZone> safeZones;  // ← no initializer here

  SecurityProfile({
    required this.faceEmbedding,
    this.behaviourMean = const [0.0, 0.0, 0.0],
    this.behaviourStd = const [1.0, 1.0, 1.0],
    this.samples = 0,
    List<SafeZone>? safeZones,  // ← nullable optional param (can be null or const list)
  }) : safeZones = safeZones ?? [];  // ← always mutable empty list if null

  // Optional: helper method to make code cleaner when adding zones
  void addSafeZone(SafeZone zone) {
    safeZones.add(zone);
  }
}

@HiveType(typeId: 1)
class SafeZone {
  @HiveField(0)
  final String title;

  @HiveField(1)
  final double latitude;

  @HiveField(2)
  final double longitude;

  @HiveField(3)
  final double radiusMeters;

  SafeZone({
    required this.title,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });
}