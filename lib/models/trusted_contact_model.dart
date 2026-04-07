import 'package:cloud_firestore/cloud_firestore.dart';

class TrustedContactModel {
  final String id;
  final String userId; // Owner's user ID
  final String contactName;
  final String contactEmail;
  final String contactPhone;
  final String relationship;
  final String? linkedUserId; // Matched app user for tracking
  final String permissionStatus; // pending, approved, revoked
  final String? verificationCode;
  final DateTime? verifiedAt;
  final DateTime createdAt;

  const TrustedContactModel({
    required this.id,
    required this.userId,
    required this.contactName,
    required this.contactEmail,
    required this.contactPhone,
    required this.relationship,
    this.linkedUserId,
    this.permissionStatus = 'pending',
    this.verificationCode,
    this.verifiedAt,
    required this.createdAt,
  });

  bool get isApproved => permissionStatus == 'approved';
  bool get isPending => permissionStatus == 'pending';
  bool get isRevoked => permissionStatus == 'revoked';

  factory TrustedContactModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TrustedContactModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      contactName: data['contactName'] ?? '',
      contactEmail: data['contactEmail'] ?? '',
      contactPhone: data['contactPhone'] ?? '',
      relationship: data['relationship'] ?? '',
      linkedUserId: data['linkedUserId'],
      permissionStatus: data['permissionStatus'] ?? 'pending',
      verificationCode: data['verificationCode'],
      verifiedAt: (data['verifiedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'contactName': contactName,
      'contactEmail': contactEmail,
      'contactPhone': contactPhone,
      'relationship': relationship,
      'linkedUserId': linkedUserId,
      'permissionStatus': permissionStatus,
      'verificationCode': verificationCode,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  TrustedContactModel copyWith({
    String? id,
    String? userId,
    String? contactName,
    String? contactEmail,
    String? contactPhone,
    String? relationship,
    String? linkedUserId,
    String? permissionStatus,
    String? verificationCode,
    DateTime? verifiedAt,
    DateTime? createdAt,
  }) {
    return TrustedContactModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      contactName: contactName ?? this.contactName,
      contactEmail: contactEmail ?? this.contactEmail,
      contactPhone: contactPhone ?? this.contactPhone,
      relationship: relationship ?? this.relationship,
      linkedUserId: linkedUserId ?? this.linkedUserId,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      verificationCode: verificationCode ?? this.verificationCode,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
