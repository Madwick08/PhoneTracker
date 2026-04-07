import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String type; // location_update, battery_alert, lost_mode, offline_alert
  final double? latitude;
  final double? longitude;
  final int? batteryLevel;
  final bool isRead;
  final DateTime timestamp;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    this.latitude,
    this.longitude,
    this.batteryLevel,
    this.isRead = false,
    required this.timestamp,
  });

  bool get hasLocation => latitude != null && longitude != null;

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      type: data['type'] ?? '',
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      batteryLevel: data['batteryLevel'],
      isRead: data['isRead'] ?? false,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'message': message,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'batteryLevel': batteryLevel,
      'isRead': isRead,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      userId: userId,
      title: title,
      message: message,
      type: type,
      latitude: latitude,
      longitude: longitude,
      batteryLevel: batteryLevel,
      isRead: isRead ?? this.isRead,
      timestamp: timestamp,
    );
  }
}
