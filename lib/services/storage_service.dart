import 'package:hive/hive.dart';
import '../models/scan_result.dart';

class StorageService {
  static const String _boxName = 'scan_history';

  static Future<void> saveScanResult(ScanResult scanResult) async {
    final box = Hive.box<ScanResult>(_boxName);
    await box.add(scanResult);
  }

  static Future<List<ScanResult>> getScanHistory() async {
    final box = Hive.box<ScanResult>(_boxName);
    return box.values.toList().reversed.toList(); // Most recent first
  }

  static Future<void> deleteScanResult(int index) async {
    final box = Hive.box<ScanResult>(_boxName);
    await box.deleteAt(index);
  }

  static Future<void> clearHistory() async {
    final box = Hive.box<ScanResult>(_boxName);
    await box.clear();
  }

  static Future<ScanResult?> getScanResult(int index) async {
    final box = Hive.box<ScanResult>(_boxName);
    if (index < box.length) {
      return box.getAt(index);
    }
    return null;
  }

  static int get historyCount {
    final box = Hive.box<ScanResult>(_boxName);
    return box.length;
  }
}
