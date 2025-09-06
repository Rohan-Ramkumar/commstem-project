import 'package:hive/hive.dart';

part 'scan_result.g.dart';

@HiveType(typeId: 0)
class ScanResult extends HiveObject {
  @HiveField(0)
  String imagePath;

  @HiveField(1)
  String predictedLabel;

  @HiveField(2)
  double confidenceScore;

  @HiveField(3)
  String riskLevel;

  @HiveField(4)
  DateTime timestamp;

  @HiveField(5)
  String whyText;

  @HiveField(6)
  List<String> suggestedActions;

  @HiveField(7)
  double humidity;

  @HiveField(8)
  double temperature;

  ScanResult({
    required this.imagePath,
    required this.predictedLabel,
    required this.confidenceScore,
    required this.riskLevel,
    required this.timestamp,
    required this.whyText,
    required this.suggestedActions,
    required this.humidity,
    required this.temperature,
  });
}
