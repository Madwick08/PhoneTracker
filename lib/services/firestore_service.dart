import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/user_model.dart';
import '../models/location_model.dart';
import '../models/trusted_contact_model.dart';
import '../models/notification_model.dart';
import '../core/constants/app_constants.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // ─── USER ──────────────────────────────────────────

  /// Stream of the current user's document
  Stream<UserModel?> userStream(String userId) {
    return _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromFirestore(doc) : null);
  }

  Future<UserModel?> getUser(String userId) async {
    final doc = await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .get();
    return doc.exists ? UserModel.fromFirestore(doc) : null;
  }

  /// Stream the battery level directly from the user document.
  /// Updated by every location upload — always reflects the contact's real battery.
  Stream<int?> userBatteryStream(String userId) {
    return _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      final data = doc.data() as Map<String, dynamic>?;
      final level = data?['batteryLevel'];
      if (level == null) return null;
      return (level as num).toInt();
    });
  }

  /// Resolve a user by trusted contact details (email/phone).
  Future<String?> getUserIdByContact({
    required String email,
    required String phone,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = _normalizePhone(phone);

    // Fast path: try direct queries first.
    final emailCandidates = <String>{
      email.trim(),
      normalizedEmail,
    }..removeWhere((e) => e.isEmpty);

    for (final candidate in emailCandidates) {
      final snapshot = await _db
          .collection(AppConstants.usersCollection)
          .where('email', isEqualTo: candidate)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) return snapshot.docs.first.id;
    }

    final phoneCandidates = <String>{
      phone.trim(),
      normalizedPhone,
    }..removeWhere((p) => p.isEmpty);

    for (final candidate in phoneCandidates) {
      final snapshot = await _db
          .collection(AppConstants.usersCollection)
          .where('phone', isEqualTo: candidate)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) return snapshot.docs.first.id;
    }

    // Fallback: scan small user set and compare normalized values in-memory.
    final fallbackSnapshot =
        await _db.collection(AppConstants.usersCollection).limit(200).get();
    for (final doc in fallbackSnapshot.docs) {
      final data = doc.data();
      final docEmail = (data['email'] as String? ?? '').trim().toLowerCase();
      final docPhone = _normalizePhone(data['phone'] as String? ?? '');
      if (docEmail.isNotEmpty && docEmail == normalizedEmail) {
        return doc.id;
      }
      if (docPhone.isNotEmpty &&
          normalizedPhone.isNotEmpty &&
          _phonesMatch(docPhone, normalizedPhone)) {
        return doc.id;
      }
    }

    return null;
  }

  String _normalizePhone(String input) {
    final digitsOnly = input.replaceAll(RegExp(r'\D'), '');
    return digitsOnly;
  }

  bool _phonesMatch(String a, String b) {
    if (a == b) return true;
    if (a.length >= 10 && b.length >= 10) {
      return a.substring(a.length - 10) == b.substring(b.length - 10);
    }
    return false;
  }

  Future<void> updateContactLinkedUserId(
      String contactId, String linkedUserId) async {
    await _db
        .collection(AppConstants.trustedContactsCollection)
        .doc(contactId)
        .update({
      'linkedUserId': linkedUserId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.usersCollection).doc(userId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateFcmToken(String userId, String token) async {
    await updateUser(userId, {'fcmToken': token});
  }

  Future<void> updateBatteryLevel(String userId, int level) async {
    await updateUser(userId, {'batteryLevel': level});
  }

  Future<void> setLostMode(String userId, bool isLostMode) async {
    await updateUser(userId, {'isLostMode': isLostMode});
  }

  // ─── LOCATIONS ──────────────────────────────────────────

  /// Upload a new location document
  Future<LocationModel> uploadLocation(LocationModel location) async {
    final id = _uuid.v4();
    await _db
        .collection(AppConstants.locationsCollection)
        .doc(location.userId)
        .collection('history')
        .doc(id)
        .set(location.toFirestore());

    // Also update lastKnownLocation on the user doc
    await updateUser(location.userId, {
      'lastKnownLocation': {
        'latitude': location.latitude,
        'longitude': location.longitude,
        'batteryLevel': location.batteryLevel,
        'timestamp': Timestamp.fromDate(location.timestamp),
        'accuracy': location.accuracy,
      },
      'batteryLevel': location.batteryLevel,
    });

    return LocationModel(
      id: id,
      userId: location.userId,
      latitude: location.latitude,
      longitude: location.longitude,
      batteryLevel: location.batteryLevel,
      accuracy: location.accuracy,
      altitude: location.altitude,
      speed: location.speed,
      address: location.address,
      timestamp: location.timestamp,
      isLostMode: location.isLostMode,
    );
  }

  /// Stream of latest location for a user
  Stream<LocationModel?> latestLocationStream(String userId) {
    return _db
        .collection(AppConstants.locationsCollection)
        .doc(userId)
        .collection('history')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return LocationModel.fromFirestore(snapshot.docs.first);
    });
  }

  /// Get location history (last N records)
  Future<List<LocationModel>> getLocationHistory(String userId,
      {int limit = 50}) async {
    final snapshot = await _db
        .collection(AppConstants.locationsCollection)
        .doc(userId)
        .collection('history')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();
    return snapshot.docs.map(LocationModel.fromFirestore).toList();
  }

  // ─── TRUSTED CONTACTS ──────────────────────────────────────────

  Stream<List<TrustedContactModel>> trustedContactsStream(String userId) {
    return _db
        .collection(AppConstants.trustedContactsCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(TrustedContactModel.fromFirestore).toList());
  }

  Future<List<TrustedContactModel>> getTrustedContacts(String userId) async {
    final snapshot = await _db
        .collection(AppConstants.trustedContactsCollection)
        .where('userId', isEqualTo: userId)
        .get();
    return snapshot.docs.map(TrustedContactModel.fromFirestore).toList();
  }

  Future<TrustedContactModel> addTrustedContact(
      TrustedContactModel contact) async {
    final docRef = await _db
        .collection(AppConstants.trustedContactsCollection)
        .add(contact.toFirestore());
    // Also add the contact ID to the user doc
    await _db
        .collection(AppConstants.usersCollection)
        .doc(contact.userId)
        .update({
      'trustedContacts': FieldValue.arrayUnion([docRef.id]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return contact.copyWith(id: docRef.id);
  }

  Future<void> updateContactPermission(
      String contactId, String status) async {
    await _db
        .collection(AppConstants.trustedContactsCollection)
        .doc(contactId)
        .update({
      'permissionStatus': status,
      'verifiedAt':
          status == 'approved' ? FieldValue.serverTimestamp() : null,
    });
  }

  Future<void> deleteContact(String contactId, String userId) async {
    await _db
        .collection(AppConstants.trustedContactsCollection)
        .doc(contactId)
        .delete();
    await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .update({
      'trustedContacts': FieldValue.arrayRemove([contactId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveOtpCode(
      String contactId, String code, DateTime expiry) async {
    await _db
        .collection(AppConstants.trustedContactsCollection)
        .doc(contactId)
        .update({
      'verificationCode': code,
      'verificationExpiry': Timestamp.fromDate(expiry),
    });
  }

  Future<bool> verifyOtpCode(String contactId, String code) async {
    final doc = await _db
        .collection(AppConstants.trustedContactsCollection)
        .doc(contactId)
        .get();
    if (!doc.exists) return false;
    final data = doc.data() as Map<String, dynamic>;
    final storedCode = data['verificationCode'] as String?;
    final expiryTs = data['verificationExpiry'] as Timestamp?;
    if (storedCode == null || expiryTs == null) return false;
    if (DateTime.now().isAfter(expiryTs.toDate())) return false;
    return storedCode == code;
  }

  // ─── NOTIFICATIONS ──────────────────────────────────────────

  Stream<List<NotificationModel>> notificationsStream(String userId) {
    return _db
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(NotificationModel.fromFirestore).toList());
  }

  Future<void> addNotification(NotificationModel notification) async {
    await _db
        .collection(AppConstants.notificationsCollection)
        .add(notification.toFirestore());
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _db
        .collection(AppConstants.notificationsCollection)
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> markAllNotificationsRead(String userId) async {
    final batch = _db.batch();
    final snapshot = await _db
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}
