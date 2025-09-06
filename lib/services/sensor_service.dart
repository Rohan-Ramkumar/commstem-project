import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
// import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

class SensorService {
  final StreamController<Map<String, dynamic>> _sensorController = 
      StreamController<Map<String, dynamic>>.broadcast();
  
  Stream<Map<String, dynamic>> get sensorStream => _sensorController.stream;
  
  dynamic _bluetoothConnection;
  bool _isConnected = false;
  Timer? _simulationTimer;
  
  // Simulated sensor values
  double _simulatedHumidity = 60.0;
  double _simulatedTemperature = 25.0;
  final Random _random = Random();

  SensorService() {
    _startSimulation();
    _attemptBluetoothConnection();
  }

  void _startSimulation() {
    _simulationTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!_isConnected) {
        // Simulate realistic sensor variations
        _simulatedHumidity += (_random.nextDouble() - 0.5) * 4;
        _simulatedHumidity = _simulatedHumidity.clamp(30.0, 90.0);
        
        _simulatedTemperature += (_random.nextDouble() - 0.5) * 2;
        _simulatedTemperature = _simulatedTemperature.clamp(15.0, 35.0);
        
        _sensorController.add({
          'humidity': _simulatedHumidity,
          'temperature': _simulatedTemperature,
          'connected': false,
          'timestamp': DateTime.now(),
        });
      }
    });
  }

  Future<void> _attemptBluetoothConnection() async {
    if (kIsWeb) {
      // Bluetooth not supported on web, skip
      return;
    }
    
    try {
      // Bluetooth functionality disabled for web compatibility
      print('Bluetooth connection not available on this platform');
    } catch (e) {
      print('Bluetooth connection error: $e');
    }
  }

  Future<void> _connectToDevice(dynamic device) async {
    // Bluetooth functionality disabled for web compatibility
    print('Bluetooth connection not available on this platform');
  }

  void _onDataReceived(dynamic data) {
    try {
      String dataString = String.fromCharCodes(data);
      print('Received data: $dataString');
      
      // Parse data format: "H:65.2,T:24.8\n"
      List<String> parts = dataString.trim().split(',');
      
      double? humidity;
      double? temperature;
      
      for (String part in parts) {
        if (part.startsWith('H:')) {
          humidity = double.tryParse(part.substring(2));
        } else if (part.startsWith('T:')) {
          temperature = double.tryParse(part.substring(2));
        }
      }
      
      if (humidity != null && temperature != null) {
        _sensorController.add({
          'humidity': humidity,
          'temperature': temperature,
          'connected': true,
          'timestamp': DateTime.now(),
        });
      }
    } catch (e) {
      print('Error parsing sensor data: $e');
    }
  }

  void _handleDisconnection() {
    _isConnected = false;
    _bluetoothConnection?.close();
    _bluetoothConnection = null;
    
    // Resume simulation
    _sensorController.add({
      'humidity': _simulatedHumidity,
      'temperature': _simulatedTemperature,
      'connected': false,
      'timestamp': DateTime.now(),
    });
  }

  Future<List<dynamic>> getAvailableDevices() async {
    // Bluetooth functionality disabled for web compatibility
    return [];
  }

  Future<void> connectToDevice(dynamic device) async {
    // Bluetooth functionality disabled for web compatibility
    print('Bluetooth connection not available on this platform');
  }

  Future<void> disconnect() async {
    _isConnected = false;
    await _bluetoothConnection?.close();
    _bluetoothConnection = null;
    _handleDisconnection();
  }

  bool get isConnected => _isConnected;

  void dispose() {
    _simulationTimer?.cancel();
    _bluetoothConnection?.close();
    _sensorController.close();
  }
}
