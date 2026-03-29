import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/foreground_security_task.dart';
import 'auth_screen.dart';
import 'safe_zones_screen.dart';  // ← make sure this import exists

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isMonitoringActive = false;
  String _currentStatus = "Protected";
  Color _statusColor = Colors.greenAccent;
  IconData _statusIcon = Icons.verified_user;
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _setupForegroundTaskReceiver();
  }

  void _setupForegroundTaskReceiver() {
    FlutterForegroundTask.receivePort?.listen((message) {
      if (message is String && message.startsWith('ANOMALY:')) {
        final parts = message.split(':');
        final score = parts.length > 2 ? double.tryParse(parts[2])?.toStringAsFixed(2) : '?';

        setState(() {
          _currentStatus = "🚨 ANOMALY DETECTED!";
          _statusColor = Colors.redAccent;
          _statusIcon = Icons.warning_amber_rounded;
        });

        _showPinOverlay(score ?? '?');
      }
    });
  }

  Future<void> _toggleMonitoring() async {
    if (_isMonitoringActive) {
      // Stop monitoring
      await FlutterForegroundTask.stopService();
      setState(() {
        _isMonitoringActive = false;
        _currentStatus = "Monitoring Paused";
        _statusColor = Colors.orangeAccent;
        _statusIcon = Icons.security_update_warning;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Monitoring paused")),
      );
    } else {
      // Request notification permission (required for foreground service)
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }

      // Start service
      final isRunning = await FlutterForegroundTask.isRunningService;
      if (!isRunning) {
        try {
          await FlutterForegroundTask.startService(
            notificationTitle: "Guardian Active",
            notificationText: "Sensor + location monitoring running",
            callback: startCallback,
          );
          setState(() {
            _isMonitoringActive = true;
            _currentStatus = "Monitoring Active";
            _statusColor = Colors.greenAccent;
            _statusIcon = Icons.security;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Monitoring started")),
          );
        } catch (e) {
          print("Start service failed: $e");
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to start monitoring: $e")),
          );
        }
      }
    }
  }

  void _showPinOverlay(String score) {
    _overlayEntry?.remove();
    _overlayEntry = OverlayEntry(
      builder: (context) => Material(
        color: Colors.black.withOpacity(0.92),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, size: 140, color: Colors.redAccent),
                const SizedBox(height: 30),
                const Text(
                  "ANOMALY DETECTED!",
                  style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  "Possible unauthorized movement or location change (score: $score)",
                  style: const TextStyle(fontSize: 18, color: Colors.yellowAccent),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 50),
                const Text("Enter PIN to unlock", style: TextStyle(fontSize: 18, color: Colors.white70)),
                const SizedBox(height: 16),
                SizedBox(
                  width: 240,
                  child: TextField(
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 36, color: Colors.white),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.15),
                      hintText: "1234",
                      hintStyle: const TextStyle(color: Colors.white54),
                    ),
                    onSubmitted: (value) {
                      if (value == "1234") {
                        _overlayEntry?.remove();
                        setState(() {
                          _currentStatus = "Monitoring Active";
                          _statusColor = Colors.greenAccent;
                        });
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Wrong PIN")),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    super.dispose();
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 28),
      label: Text(
        label,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 6,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Adaptive Guardian"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Settings coming soon")),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.grey.shade900,
              Colors.black,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Status Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  color: Colors.grey.shade800.withOpacity(0.85),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          _statusIcon,
                          size: 80,
                          color: _statusColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _currentStatus,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: _statusColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isMonitoringActive
                              ? "Sensors + location watching for suspicious activity"
                              : "Monitoring is currently paused",
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Spacer(),

              // Quick Action Buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  children: [
                    _buildActionButton(
                      label: _isMonitoringActive ? "Pause Monitoring" : "Start Monitoring",
                      icon: _isMonitoringActive ? Icons.pause_circle : Icons.play_circle,
                      color: _isMonitoringActive ? Colors.orange : Colors.green,
                      onPressed: _toggleMonitoring,
                    ),
                    const SizedBox(height: 16),
                    _buildActionButton(
                      label: "Re-Verify Face",
                      icon: Icons.face,
                      color: Colors.blueAccent,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => AuthScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildActionButton(
                      label: "Manage Safe Zones",
                      icon: Icons.location_city,
                      color: Colors.tealAccent,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => SafeZonesScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildActionButton(
                      label: "View Security Log",
                      icon: Icons.history,
                      color: Colors.purpleAccent,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Security log - coming soon")),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 2),

              // Footer note
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  "Secured with face verification + sensor & location monitoring\nKeep the app running for full protection",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}