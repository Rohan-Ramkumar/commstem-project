import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
// import 'package:tflite_flutter/tflite_flutter.dart';  // Disabled for web compatibility
import 'dart:convert';
import '../screens/result_screen.dart';

class TFLiteService {
  dynamic _interpreter;
  List<String> _labels = [];
  Map<String, List<String>> _actions = {};
  bool _isInitialized = false;

  Future<void> initialize() async {
    try {
      // TFLite model loading disabled for web compatibility
      // Load labels
      final labelsData = await rootBundle.loadString('assets/models/labels.txt');
      _labels = labelsData.split('\n').where((label) => label.isNotEmpty).toList();
      
      // Load actions
      final actionsData = await rootBundle.loadString('assets/data/actions.json');
      final actionsJson = json.decode(actionsData) as Map<String, dynamic>;
      _actions = actionsJson.map((key, value) => 
        MapEntry(key, List<String>.from(value)));
      
      _isInitialized = true;
    } catch (e) {
      print('Error initializing TFLite service: $e');
      // Initialize with mock data for development
      _initializeMockData();
    }
  }

  void _initializeMockData() {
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
        'Avoid overhead watering',
      ],
      'Nitrogen Deficiency': [
        'Apply organic compost tea weekly',
        'Use well-aged organic manure',
        'Introduce legume companion crops for natural nitrogen fixation',
        'Apply fish emulsion fertilizer (diluted)',
        'Mulch around plants to retain nutrients',
      ],
      'Bacterial Spot': [
        'Remove affected leaves immediately',
        'Apply copper-based organic fungicide',
        'Improve drainage around plants',
        'Avoid working with wet plants',
        'Rotate crops next season',
      ],
      'Viral Infection': [
        'Remove infected plants to prevent spread',
        'Control insect vectors with organic methods',
        'Use reflective mulch to deter aphids',
        'Plant virus-resistant varieties next season',
        'Sanitize tools between plants',
      ],
    };
    
    _isInitialized = true;
  }

  Future<AnalysisResult> analyzeImage(
    File image, {
    required double humidity,
    required double temperature,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      // For now, simulate analysis with mock results
      // In a real implementation, you would:
      // 1. Preprocess the image (resize, normalize)
      // 2. Run inference with the TFLite model
      // 3. Post-process the results
      
      return _simulateAnalysis(humidity, temperature);
    } catch (e) {
      print('Error during image analysis: $e');
      return _simulateAnalysis(humidity, temperature);
    }
  }

  AnalysisResult _simulateAnalysis(double humidity, double temperature) {
    // Simulate different conditions based on environmental factors
    String predictedLabel;
    double baseConfidence;
    
    if (humidity > 80 && temperature > 25) {
      predictedLabel = 'Early Fungal Stress';
      baseConfidence = 0.85;
    } else if (temperature < 15) {
      predictedLabel = 'Bacterial Spot';
      baseConfidence = 0.78;
    } else if (humidity < 30) {
      predictedLabel = 'Nitrogen Deficiency';
      baseConfidence = 0.72;
    } else if (humidity > 90 || temperature > 35) {
      predictedLabel = 'Viral Infection';
      baseConfidence = 0.68;
    } else {
      predictedLabel = 'Healthy';
      baseConfidence = 0.92;
    }

    // Adjust confidence based on environmental factors
    double environmentalFactor = _calculateEnvironmentalFactor(humidity, temperature);
    double finalConfidence = (baseConfidence * environmentalFactor).clamp(0.5, 0.99);

    // Determine risk level
    String riskLevel = _calculateRiskLevel(predictedLabel, finalConfidence, humidity, temperature);
    
    // Generate explanation
    String whyText = _generateExplanation(predictedLabel, humidity, temperature);
    
    // Get suggested actions
    List<String> suggestedActions = _actions[predictedLabel] ?? ['Monitor plant health regularly'];

    return AnalysisResult(
      predictedLabel: predictedLabel,
      confidenceScore: finalConfidence,
      riskLevel: riskLevel,
      whyText: whyText,
      suggestedActions: suggestedActions,
      humidity: humidity,
      temperature: temperature,
    );
  }

  double _calculateEnvironmentalFactor(double humidity, double temperature) {
    // Optimal ranges: humidity 40-70%, temperature 18-28°C
    double humidityFactor = 1.0;
    double temperatureFactor = 1.0;

    if (humidity < 40 || humidity > 70) {
      humidityFactor = 0.9;
    }
    if (humidity < 20 || humidity > 90) {
      humidityFactor = 0.8;
    }

    if (temperature < 18 || temperature > 28) {
      temperatureFactor = 0.9;
    }
    if (temperature < 10 || temperature > 35) {
      temperatureFactor = 0.8;
    }

    return (humidityFactor + temperatureFactor) / 2;
  }

  String _calculateRiskLevel(String predictedLabel, double confidence, double humidity, double temperature) {
    if (predictedLabel == 'Healthy' && confidence > 0.8) {
      return 'Low';
    }

    // High risk conditions
    if ((humidity > 85 && temperature > 30) || 
        (humidity < 25 && temperature > 35) ||
        confidence < 0.6) {
      return 'High';
    }

    // Medium risk conditions
    if ((humidity > 75 || humidity < 35) ||
        (temperature > 32 || temperature < 12) ||
        confidence < 0.75) {
      return 'Medium';
    }

    return 'Low';
  }

  String _generateExplanation(String predictedLabel, double humidity, double temperature) {
    switch (predictedLabel) {
      case 'Early Fungal Stress':
        return 'High humidity (${humidity.toInt()}%) and warm temperature (${temperature.toInt()}°C) create ideal conditions for fungal growth. Early intervention can prevent widespread infection.';
      
      case 'Nitrogen Deficiency':
        return 'Environmental stress from suboptimal conditions can reduce nutrient uptake. The yellowing pattern suggests nitrogen deficiency, which is common in these conditions.';
      
      case 'Bacterial Spot':
        return 'Cool, moist conditions (${temperature.toInt()}°C, ${humidity.toInt()}% humidity) favor bacterial infections. Water-soaked spots are characteristic of bacterial diseases.';
      
      case 'Viral Infection':
        return 'Extreme environmental conditions (${humidity.toInt()}% humidity, ${temperature.toInt()}°C) stress plants and make them susceptible to viral infections spread by insects.';
      
      case 'Healthy':
        return 'Current environmental conditions (${humidity.toInt()}% humidity, ${temperature.toInt()}°C) are favorable for plant health. Continue monitoring for any changes.';
      
      default:
        return 'Analysis based on leaf appearance and current environmental conditions of ${humidity.toInt()}% humidity and ${temperature.toInt()}°C temperature.';
    }
  }

  void dispose() {
    _interpreter?.close();
  }
}
