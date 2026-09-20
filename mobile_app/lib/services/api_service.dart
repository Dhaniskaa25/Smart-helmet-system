import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/telemetry_model.dart';

class ApiService extends ChangeNotifier {
  // Default to localhost, configurable at runtime
  String _baseUrl = 'http://127.0.0.1:8000';
  final int deviceId = 1;

  DeviceStatus? _currentStatus;
  List<TelemetryPoint> _recentPoints = [];
  List<AlertItem> _alerts = [];
  bool _isLoading = false;
  String? _errorMessage;

  DeviceStatus? get currentStatus => _currentStatus;
  List<TelemetryPoint> get recentPoints => _recentPoints;
  List<AlertItem> get alerts => _alerts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get baseUrl => _baseUrl;

  void setBaseUrl(String url) {
    _baseUrl = url;
    notifyListeners();
  }

  /// Polls FastAPI backend for the latest motorcycle & helmet telemetry
  Future<void> fetchRealtimeStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v1/mobile/status/$deviceId'),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _currentStatus = DeviceStatus.fromJson(data);
        _errorMessage = null;
      } else {
        _errorMessage = 'Server returned ${response.statusCode}';
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';
    } finally {
      notifyListeners();
    }
  }

  /// Fetches historical GPS coordinates for drawing the Leaflet polyline trail
  Future<void> fetchRecentPoints({int limit = 50}) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v1/mobile/telemetry/recent/$deviceId?limit=$limit'),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final List<dynamic> list = json.decode(response.body);
        _recentPoints = list.map((item) => TelemetryPoint.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('Failed to fetch breadcrumb trail: $e');
    } finally {
      notifyListeners();
    }
  }

  /// Fetches safety infractions
  Future<void> fetchAlerts({int limit = 20}) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v1/mobile/alerts/$deviceId?limit=$limit'),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final List<dynamic> list = json.decode(response.body);
        _alerts = list.map((item) => AlertItem.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('Failed to fetch alerts: $e');
    } finally {
      notifyListeners();
    }
  }
}

