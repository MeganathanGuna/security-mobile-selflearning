import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../models/security_profile.dart';
import '../services/face_service.dart';
import 'home_screen.dart';
import 'package:self_learning_mobile_security/screens/auth_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  String _statusMessage = "Looking for your face...";
  Color _statusColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _statusMessage = "No camera found";
          _statusColor = Colors.red;
        });
        return;
      }

      _controller = CameraController(
        cameras[1], // front camera
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
      });

      // Auto-verify after short preview delay
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _isCameraInitialized && !_isProcessing) {
          _verifyFace();
        }
      });
    } catch (e) {
      print("Camera init error: $e");
      setState(() {
        _statusMessage = "Camera error. Tap to retry.";
        _statusColor = Colors.red;
      });
    }
  }

  Future<void> _verifyFace() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    setState(() {
      _isProcessing = true;
      _statusMessage = "Verifying...";
      _statusColor = Colors.yellow;
    });

    try {
      final XFile photo = await _controller!.takePicture();
      final tempDir = await getTemporaryDirectory();
      final imagePath = '${tempDir.path}/verify_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(photo.path).copy(imagePath);

      final currentEmbedding = await FaceService.getEmbedding(File(imagePath));

      final box = Hive.box<SecurityProfile>('security');
      final profile = box.get('user');

      if (profile == null) {
        // First time → enroll as owner
        await box.put(
          'user',
          SecurityProfile(faceEmbedding: currentEmbedding),
        );
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
        return;
      }

      final similarity = FaceService.cosineSimilarity(
        currentEmbedding,
        profile.faceEmbedding,
      );

      if (similarity >= 0.75) {
        // Owner → proceed
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
      } else {
        // Not owner
        setState(() {
          _statusMessage = "Face not recognized";
          _statusColor = Colors.red;
        });
        _showPinOverlay();
      }
    } catch (e) {
      print("Verification error: $e");
      setState(() {
        _statusMessage = "Verification failed";
        _statusColor = Colors.red;
      });
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showPinOverlay() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("Unauthorized", style: TextStyle(color: Colors.red)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter PIN to unlock", style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 20),
            TextField(
              obscureText: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 28),
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.white.withOpacity(0.1),
                hintText: "PIN",
                hintStyle: const TextStyle(color: Colors.white54),
              ),
              onSubmitted: (value) {
                if (value == "1234") { // ← Change this later!
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const HomeScreen()),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Wrong PIN")),
                  );
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Live camera preview
          if (_isCameraInitialized && _controller != null && _controller!.value.isInitialized)
            SizedBox.expand(
              child: CameraPreview(_controller!),
            ),

          // Overlay UI
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      fontSize: 22,
                      color: _statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const Spacer(),

                if (_isProcessing)
                  const CircularProgressIndicator(color: Colors.yellow),

                const SizedBox(height: 40),

                if (!_isProcessing)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: ElevatedButton.icon(
                      onPressed: _verifyFace,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text("Retry Verification", style: TextStyle(fontSize: 18)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                const Spacer(flex: 3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}