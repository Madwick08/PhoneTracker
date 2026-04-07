import 'package:cloud_firestore/cloud_firestore.dart';

class LocationModel {
  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final int batteryLevel;
  final double accuracy;
  final double? altitude;
  final double? speed;
  final String? address;
  final DateTime timestamp;
  final bool isLostMode;

  const LocationModel({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.batteryLevel,
    this.accuracy = 0.0,
    this.altitude,
    this.speed,
    this.address,
    required this.timestamp,
    this.isLostMode = false,
  });

  factory LocationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LocationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      batteryLevel: data['batteryLevel'] ?? 100,
      accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0.0,
      altitude: (data['altitude'] as num?)?.toDouble(),
      speed: (data['speed'] as num?)?.toDouble(),
      address: data['address'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isLostMode: data['isLostMode'] ?? false,
    );
  }

  factory LocationModel.fromMap(Map<String, dynamic> data, String id) {
    return LocationModel(
      id: id,
      userId: data['userId'] ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      batteryLevel: data['batteryLevel'] ?? 100,
      accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0.0,
      altitude: (data['altitude'] as num?)?.toDouble(),
      speed: (data['speed'] as num?)?.toDouble(),
      address: data['address'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isLostMode: data['isLostMode'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'latitude': latitude,
      'longitude': longitude,
      'batteryLevel': batteryLevel,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'address': address,
      'timestamp': Timestamp.fromDate(timestamp),
      'isLostMode': isLostMode,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'latitude': latitude,
      'longitude': longitude,
      'batteryLevel': batteryLevel,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'address': address,
      'timestamp': timestamp.toIso8601String(),
      'isLostMode': isLostMode,
    };
  }
}
