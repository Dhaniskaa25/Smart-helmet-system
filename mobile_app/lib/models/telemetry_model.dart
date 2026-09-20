class DeviceStatus {
  final int deviceId;
  final String deviceName;
  final String? vehiclePlate;
  final bool helmetWorn;
  final bool alcoholDetected;
  final double alcoholValue;
  final bool ignitionLocked;
  final double? latitude;
  final double? longitude;
  final double speed;
  final DateTime lastUpdated;
  final int activeAlertsCount;

  DeviceStatus({
    required this.deviceId,
    required this.deviceName,
    this.vehiclePlate,
    required this.helmetWorn,
    required this.alcoholDetected,
    required this.alcoholValue,
    required this.ignitionLocked,
    this.latitude,
    this.longitude,
    required this.speed,
    required this.lastUpdated,
    required this.activeAlertsCount,
  });

  factory DeviceStatus.fromJson(Map<String, dynamic> json) {
    return DeviceStatus(
      deviceId: json['device_id'] ?? 1,
      deviceName: json['device_name'] ?? 'Smart Bike',
      vehiclePlate: json['vehicle_plate'],
      helmetWorn: json['helmet_worn'] ?? false,
      alcoholDetected: json['alcohol_detected'] ?? false,
      alcoholValue: (json['alcohol_value'] as num?)?.toDouble() ?? 0.0,
      ignitionLocked: json['ignition_locked'] ?? true,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      lastUpdated: DateTime.tryParse(json['last_updated'] ?? '') ?? DateTime.now(),
      activeAlertsCount: json['active_alerts_count'] ?? 0,
    );
  }
}

class TelemetryPoint {
  final int id;
  final double latitude;
  final double longitude;
  final double speed;
  final bool helmetWorn;
  final bool alcoholDetected;
  final bool ignitionLocked;
  final DateTime recordedAt;

  TelemetryPoint({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.helmetWorn,
    required this.alcoholDetected,
    required this.ignitionLocked,
    required this.recordedAt,
  });

  factory TelemetryPoint.fromJson(Map<String, dynamic> json) {
    return TelemetryPoint(
      id: json['id'] ?? 0,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      helmetWorn: json['helmet_worn'] ?? false,
      alcoholDetected: json['alcohol_detected'] ?? false,
      ignitionLocked: json['ignition_locked'] ?? true,
      recordedAt: DateTime.tryParse(json['recorded_at'] ?? '') ?? DateTime.now(),
    );
  }
}

class AlertItem {
  final int id;
  final int deviceId;
  final String alertType;
  final String severity;
  final double? alcoholValue;
  final double? speed;
  final double? latitude;
  final double? longitude;
  final bool resolved;
  final String? details;
  final DateTime createdAt;

  AlertItem({
    required this.id,
    required this.deviceId,
    required this.alertType,
    required this.severity,
    this.alcoholValue,
    this.speed,
    this.latitude,
    this.longitude,
    required this.resolved,
    this.details,
    required this.createdAt,
  });

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    return AlertItem(
      id: json['id'] ?? 0,
      deviceId: json['device_id'] ?? 0,
      alertType: json['alert_type'] ?? 'UNKNOWN',
      severity: json['severity'] ?? 'HIGH',
      alcoholValue: (json['alcohol_value'] as num?)?.toDouble(),
      speed: (json['speed'] as num?)?.toDouble(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      resolved: json['resolved'] ?? false,
      details: json['details'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}

