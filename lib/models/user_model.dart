import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String deviceId;
  final List<String> trustedContacts; // List of contact IDs
  final Map<String, dynamic>? lastKnownLocation;
  final int batteryLevel;
  final String? fcmToken;
  final bool isLostMode;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.deviceId,
    this.trustedContacts = const [],
    this.lastKnownLocation,
    this.batteryLevel = 100,
    this.fcmToken,
    this.isLostMode = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      deviceId: data['deviceId'] ?? '',
      trustedContacts: List<String>.from(data['trustedContacts'] ?? []),
      lastKnownLocation: data['lastKnownLocation'],
      batteryLevel: data['batteryLevel'] ?? 100,
      fcmToken: data['fcmToken'],
      isLostMode: data['isLostMode'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'deviceId': deviceId,
      'trustedContacts': trustedContacts,
      'lastKnownLocation': lastKnownLocation,
      'batteryLevel': batteryLevel,
      'fcmToken': fcmToken,
      'isLostMode': isLostMode,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? deviceId,
    List<String>? trustedContacts,
    Map<String, dynamic>? lastKnownLocation,
    int? batteryLevel,
    String? fcmToken,
    bool? isLostMode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      deviceId: deviceId ?? this.deviceId,
      trustedContacts: trustedContacts ?? this.trustedContacts,
      lastKnownLocation: lastKnownLocation ?? this.lastKnownLocation,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      fcmToken: fcmToken ?? this.fcmToken,
      isLostMode: isLostMode ?? this.isLostMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
