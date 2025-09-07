import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'dart:convert';

class PlantDiseaseDetector {
  static PlantDiseaseDetector? _instance;
  List<String> _labels = [];
  Map<String, List<String>> _actions = {};
  bool _isInitialized = false;

  PlantDiseaseDetector._();

  static PlantDiseaseDetector get instance {
    _instance ??= PlantDiseaseDetector._();
    return _instance!;
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Load labels from your model
      final labelsData = await rootBundle.loadString('assets/models/labels.txt');
      _labels = labelsData.split('\n').where((label) => label.isNotEmpty).toList();
      
      // Load actions
      final actionsData = await rootBundle.loadString('assets/data/actions.json');
      final actionsJson = json.decode(actionsData) as Map<String, dynamic>;
      _actions = actionsJson.map((key, value) => 
        MapEntry(key, List<String>.from(value)));
      
      _isInitialized = true;
      print('Plant Disease Detector initialized with ${_labels.length} labels');
    } catch (e) {
      print('Error loading model assets: $e');
      _initializeFallbackData();
    }
  }

  void _initializeFallbackData() {
    _labels = [
      'Healthy',
      'Early Fungal Stress',
      'Nitrogen Deficiency',
      'Bacterial Spot',
      'Viral Infection',
    ];
    
    _actions = {
      'Healthy': [
        'Maintain regular watering schedule',
        'Ensure adequate sunlight exposure',
        'Continue current care routine',
      ],
      'Early Fungal Stress': [
        'Water in the morning only to reduce humidity',
        'Increase spacing between plants for better air circulation',
        'Apply neem oil dilution spray (1:10 ratio)',
        'Remove heavily infected leaves and dispose properly',
      ],
      'Nitrogen Deficiency': [
        'Apply organic compost tea weekly',
        'Use well-aged organic manure',
        'Introduce legume companion crops for natural nitrogen fixation',
        'Apply fish emulsion fertilizer (diluted)',
      ],
      'Bacterial Spot': [
        'Remove affected leaves immediately',
        'Apply copper-based organic fungicide',
        'Improve drainage around plants',
        'Avoid working with wet plants',
      ],
      'Viral Infection': [
        'Remove infected plants to prevent spread',
        'Control insect vectors with organic methods',
        'Use reflective mulch to deter aphids',
        'Plant virus-resistant varieties next season',
      ],
    };
    
    _isInitialized = true;
  }

  Future<PlantDiseaseResult> analyzeImage(File imageFile) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      // For now, simulate analysis based on image characteristics
      // This can be replaced with actual TFLite inference when the package works
      final result = await _simulateInference(imageFile);
      return result;
    } catch (e) {
      print('Error during analysis: $e');
      return _getFallbackResult();
    }
  }

  Future<PlantDiseaseResult> _simulateInference(File imageFile) async {
    // Read and analyze image for basic characteristics
    final imageBytes = await imageFile.readAsBytes();
    final image = img.decodeImage(imageBytes);
    
    if (image == null) {
      return _getFallbackResult();
    }

    // Simple heuristic based on image properties
    final avgBrightness = _calculateAverageBrightness(image);
    final greenRatio = _calculateGreenRatio(image);
    
    String predictedLabel;
    double confidence;
    
    if (greenRatio < 0.3) {
      predictedLabel = 'Nitrogen Deficiency';
      confidence = 0.75;
    } else if (avgBrightness < 100) {
      predictedLabel = 'Bacterial Spot';
      confidence = 0.70;
    } else if (greenRatio > 0.7 && avgBrightness > 150) {
      predictedLabel = 'Healthy';
      confidence = 0.85;
    } else {
      predictedLabel = 'Early Fungal Stress';
      confidence = 0.65;
    }

    return PlantDiseaseResult(
      predictedLabel: predictedLabel,
      confidence: confidence,
      suggestedActions: _actions[predictedLabel] ?? [],
    );
  }

  double _calculateAverageBrightness(img.Image image) {
    int totalBrightness = 0;
    int pixelCount = 0;
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final brightness = (pixel.r + pixel.g + pixel.b) / 3;
        totalBrightness += brightness.round();
        pixelCount++;
      }
    }
    
    return pixelCount > 0 ? totalBrightness / pixelCount : 128.0;
  }

  double _calculateGreenRatio(img.Image image) {
    int greenPixels = 0;
    int totalPixels = 0;
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        if (pixel.g > pixel.r && pixel.g > pixel.b) {
          greenPixels++;
        }
        totalPixels++;
      }
    }
    
    return totalPixels > 0 ? greenPixels / totalPixels : 0.0;
  }

  PlantDiseaseResult _getFallbackResult() {
    return PlantDiseaseResult(
      predictedLabel: 'Healthy',
      confidence: 0.60,
      suggestedActions: _actions['Healthy'] ?? [],
    );
  }

  List<String> get labels => List.from(_labels);
}

class PlantDiseaseResult {
  final String predictedLabel;
  final double confidence;
  final List<String> suggestedActions;

  PlantDiseaseResult({
    required this.predictedLabel,
    required this.confidence,
    required this.suggestedActions,
  });
}
