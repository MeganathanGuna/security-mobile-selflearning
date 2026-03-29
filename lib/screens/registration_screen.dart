import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/face_service.dart';
import '../models/security_profile.dart';
import 'home_screen.dart';
import 'dart:io';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});
  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final List<List<double>> _embeddings = [];
  bool _loading = false;

  Future<void> _captureFace() async {
    setState(() => _loading = true);
    final cameras = await availableCameras();
    final controller = CameraController(cameras[1], ResolutionPreset.high);
    await controller.initialize();
    final image = await controller.takePicture();
    await controller.dispose();

    final embedding = await FaceService.getEmbedding(File(image.path));
    _embeddings.add(embedding);

    if (_embeddings.length >= 5) {
      final avg = List.generate(192, (i) => _embeddings.map((e) => e[i]).reduce((a, b) => a + b) / 5);
      final profile = SecurityProfile(avg);
      await Hive.box<SecurityProfile>('security').put('user', profile);
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Face ${_embeddings.length}/5 captured')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Your Face')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Look at camera and press button 5 times', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _loading ? null : _captureFace,
              child: Text(_loading ? 'Processing...' : 'Capture Face (${_embeddings.length}/5)'),
            )
          ],
        ),
      ),
    );
  }
}