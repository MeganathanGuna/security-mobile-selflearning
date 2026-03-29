import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/security_profile.dart';

class SafeZonesScreen extends StatefulWidget {
  const SafeZonesScreen({super.key});

  @override
  State<SafeZonesScreen> createState() => _SafeZonesScreenState();
}

class _SafeZonesScreenState extends State<SafeZonesScreen> {
  final _titleController = TextEditingController();
  double? _radius = 150.0; // default 150 meters

  Future<void> _addCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location services are disabled")),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location permission permanently denied")),
      );
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    String title = _titleController.text.trim();
    if (title.isEmpty) {
      title = "Zone ${_safeZones.length + 1}";
    }

    final newZone = SafeZone(
      title: title,
      latitude: position.latitude,
      longitude: position.longitude,
      radiusMeters: _radius ?? 150.0,
    );

    final box = Hive.box<SecurityProfile>('security');
    final profile = box.get('user') ?? SecurityProfile(faceEmbedding: []);
    profile.safeZones.add(newZone);
    await box.put('user', profile);

    setState(() {});
    _titleController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Added: $title")),
    );
  }

  List<SafeZone> get _safeZones {
    final profile = Hive.box<SecurityProfile>('security').get('user');
    return profile?.safeZones ?? [];
  }

  Future<void> _deleteZone(int index) async {
    final box = Hive.box<SecurityProfile>('security');
    final profile = box.get('user');
    if (profile != null) {
      profile.safeZones.removeAt(index);
      await box.put('user', profile);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Safe Zones"),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: "Zone Title (e.g. Home, Office)",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text("Radius (meters): "),
                    Slider(
                      value: _radius ?? 150,
                      min: 50,
                      max: 500,
                      divisions: 9,
                      label: "${(_radius ?? 150).toStringAsFixed(0)} m",
                      onChanged: (value) {
                        setState(() => _radius = value);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _addCurrentLocation,
                  icon: const Icon(Icons.my_location),
                  label: const Text("Save Current Location as Safe Zone"),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: _safeZones.length,
              itemBuilder: (context, index) {
                final zone = _safeZones[index];
                return ListTile(
                  title: Text(zone.title),
                  subtitle: Text(
                    "${zone.latitude.toStringAsFixed(5)}, ${zone.longitude.toStringAsFixed(5)} • ${zone.radiusMeters.toStringAsFixed(0)} m",
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteZone(index),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}