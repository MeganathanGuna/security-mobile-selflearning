import 'dart:io';
import 'dart:math' as math;

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img_lib;
import 'package:tflite_flutter/tflite_flutter.dart';

class FaceService {

  static Interpreter? _interpreter;

  static final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableContours: false,
      enableLandmarks: false,
    ),
  );

  /// Load MobileFaceNet model
  static Future<void> loadModel() async {
    if (_interpreter != null) return;

    _interpreter = await Interpreter.fromAsset(
      'assets/mobilefacenet.tflite',
    );
  }

  /// Generate face embedding from image
  static Future<List<double>> getEmbedding(File imageFile) async {

    await loadModel();

    final inputImage = InputImage.fromFile(imageFile);
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isEmpty) {
      throw Exception("No face detected in the image");
    }

    final face = faces.first;

    /// Decode image
    final bytes = await imageFile.readAsBytes();
    final image = img_lib.decodeImage(bytes);

    if (image == null) {
      throw Exception("Failed to decode image");
    }

    /// Crop face
    int x = face.boundingBox.left.toInt().clamp(0, image.width);
    int y = face.boundingBox.top.toInt().clamp(0, image.height);
    int w = face.boundingBox.width.toInt().clamp(1, image.width - x);
    int h = face.boundingBox.height.toInt().clamp(1, image.height - y);

    var cropped = img_lib.copyCrop(
      image,
      x: x,
      y: y,
      width: w,
      height: h,
    );

    /// Resize to model input
    final resized = img_lib.copyResize(
      cropped,
      width: 112,
      height: 112,
      interpolation: img_lib.Interpolation.linear,
    );

    /// Create input tensor
    final input = List.generate(
      1,
      (_) => List.generate(
        112,
        (y) => List.generate(
          112,
          (x) {
            final pixel = resized.getPixel(x, y);

            return [
              (pixel.r / 127.5) - 1.0,
              (pixel.g / 127.5) - 1.0,
              (pixel.b / 127.5) - 1.0,
            ];
          },
        ),
      ),
    );

    /// Output embedding
    var output = List.filled(192, 0.0).reshape([1, 192]);

    _interpreter!.run(input, output);

    return List<double>.from(output[0]);
  }

  /// Cosine similarity between two embeddings
  static double cosineSimilarity(List<double> a, List<double> b) {

    if (a.length != b.length) {
      throw ArgumentError("Vectors must have same length");
    }

    double dot = 0.0;
    double magA = 0.0;
    double magB = 0.0;

    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      magA += a[i] * a[i];
      magB += b[i] * b[i];
    }

    final denom = math.sqrt(magA) * math.sqrt(magB);

    if (denom == 0) return 0.0;

    return dot / denom;
  }

  /// Check if same person
  static bool isSamePerson(double similarity, {double threshold = 0.55}) {
    return similarity >= threshold;
  }
}