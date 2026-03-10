import 'dart:convert';
import 'package:http/http.dart' as http;

class SensorService {
  static const String statusUrl =
      'https://api.netpie.io/v2/device/shadow/data';

  // Credentials ของ ESP32 (สำหรับอ่านค่า shadow)
  static const String statusClientId = 'f2544c88-a796-4cdd-8103-d220c8674e7d';
  static const String statusToken = 'zXAzatARkhQY5yATFWahrixnDPcQWnHg';

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Authorization': 'Device $statusClientId:$statusToken',
  };

  /// ดึงค่า sensor ล่าสุดจาก Device Shadow
  /// คืนค่า Map: {'distance': double, 'detected': bool, 'alertCount': int}
  Future<Map<String, dynamic>> getSensorStatus() async {
    final response = await http.get(
      Uri.parse(statusUrl),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final sensorData = data['data'];
      return {
        'distance': (sensorData['distance'] as num?)?.toDouble() ?? 0.0,
        'detected': sensorData['detected'] == 1,
        'alertCount': sensorData['alert_count'] ?? 0,
      };
    } else {
      throw Exception('Failed to fetch sensor status');
    }
  }
}
