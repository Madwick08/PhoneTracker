import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/firestore_service.dart';
import '../models/trusted_contact_model.dart';
import '../core/constants/app_constants.dart';
import 'dart:math';

class ContactProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<TrustedContactModel> _contacts = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<TrustedContactModel>>? _subscription;

  /// Holds the latest battery level per linkedUserId
  final Map<String, int?> _contactBatteryLevels = {};

  /// Active battery subscriptions keyed by linkedUserId
  final Map<String, StreamSubscription<int?>> _batterySubscriptions = {};

  List<TrustedContactModel> get contacts => _contacts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get canAddMore => _contacts.length < AppConstants.maxTrustedContacts;
  int get contactCount => _contacts.length;

  /// Returns the latest known battery level for a contact, or null if unknown.
  int? getBatteryForContact(TrustedContactModel contact) {
    final linkedId = contact.linkedUserId;
    if (linkedId == null || linkedId.isEmpty) return null;
    return _contactBatteryLevels[linkedId];
  }

  /// Subscribe to live contact list from Firestore
  void subscribeToContacts(String userId) {
    _subscription?.cancel();
    _subscription = _firestoreService.trustedContactsStream(userId).listen(
      (contacts) {
        _contacts = contacts;
        _subscribeContactBatteries();
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[ContactProvider] Stream error: $e');
      },
    );
  }

  /// Start battery-level streams for every approved contact with a linkedUserId.
  void _subscribeContactBatteries() {
    // Determine which linkedUserIds we should be tracking
    final activeIds = <String>{};
    for (final contact in _contacts) {
      final id = contact.linkedUserId;
      if (id != null && id.isNotEmpty && contact.isApproved) {
        activeIds.add(id);
      }
    }

    // Cancel subscriptions no longer needed
    final toRemove = _batterySubscriptions.keys
        .where((id) => !activeIds.contains(id))
        .toList();
    for (final id in toRemove) {
      _batterySubscriptions[id]?.cancel();
      _batterySubscriptions.remove(id);
      _contactBatteryLevels.remove(id);
    }

    // Start new subscriptions — read from users/{id}.batteryLevel directly
    // so we get the contact's OWN battery, not the current user's.
    for (final id in activeIds) {
      if (_batterySubscriptions.containsKey(id)) continue;
      final sub = _firestoreService.userBatteryStream(id).listen(
        (level) {
          _contactBatteryLevels[id] = level;
          notifyListeners();
        },
        onError: (e) {
          debugPrint('[ContactProvider] Battery stream error for $id: $e');
        },
      );
      _batterySubscriptions[id] = sub;
    }
  }

  /// Add a new trusted contact
  Future<TrustedContactModel?> addContact({
    required String userId,
    required String contactName,
    required String contactEmail,
    required String contactPhone,
    required String relationship,
  }) async {
    if (!canAddMore) {
      _errorMessage =
          'You can only have ${AppConstants.maxTrustedContacts} trusted contacts';
      notifyListeners();
      return null;
    }

    _setLoading(true);
    try {
      final normalizedEmail = contactEmail.trim().toLowerCase();
      final linkedUserId = await _firestoreService.getUserIdByContact(
        email: normalizedEmail,
        phone: contactPhone,
      );
      final otp = _generateOtp();
      final expiry = DateTime.now()
          .add(Duration(minutes: AppConstants.otpExpiryMinutes));

      final contact = TrustedContactModel(
        id: '',
        userId: userId,
        contactName: contactName,
        contactEmail: normalizedEmail,
        contactPhone: contactPhone,
        relationship: relationship,
        linkedUserId: linkedUserId,
        permissionStatus: AppConstants.permissionPending,
        verificationCode: otp,
        createdAt: DateTime.now(),
      );

      final saved = await _firestoreService.addTrustedContact(contact);
      // Save OTP with expiry
      await _firestoreService.saveOtpCode(saved.id, otp, expiry);

      // Trigger EmailJS API to send OTP email
      try {
        final currentUser = await _firestoreService.getUser(userId);
        final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'service_id': 'service_n8glpi7',
            'template_id': 'template_sygx7uv',
            'user_id': 'E3Xis8T7P1Uwm2bJt',
            'template_params': {
              'email': normalizedEmail,
              'username': contactName,
              'otp': otp,
            }
          }),
        );

        if (response.statusCode == 200) {
          debugPrint('[ContactProvider] OTP email sent to $normalizedEmail');
        } else {
          debugPrint('[ContactProvider] Failed to send OTP email via EmailJS: ${response.body}');
        }
      } catch (e) {
        debugPrint('[ContactProvider] Failed to send OTP email: $e');
      }

      return saved;
    } catch (e) {
      _errorMessage = 'Failed to add contact: $e';
      debugPrint('[ContactProvider] Add error: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Verify OTP code for a contact
  Future<bool> verifyContact(String contactId, String code) async {
    _setLoading(true);
    try {
      final isValid = await _firestoreService.verifyOtpCode(contactId, code);
      if (isValid) {
        await _firestoreService.updateContactPermission(
            contactId, AppConstants.permissionApproved);
        return true;
      }
      _errorMessage = 'Invalid or expired verification code';
      return false;
    } catch (e) {
      _errorMessage = 'Verification failed: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Remove a trusted contact
  Future<void> removeContact(String contactId, String userId) async {
    _setLoading(true);
    try {
      await _firestoreService.deleteContact(contactId, userId);
    } catch (e) {
      _errorMessage = 'Failed to remove contact: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Resolve which app user this contact belongs to for live tracking
  Future<String?> resolveContactUserId(TrustedContactModel contact) async {
    try {
      if (contact.linkedUserId != null && contact.linkedUserId!.isNotEmpty) {
        return contact.linkedUserId;
      }

      final userId = await _firestoreService.getUserIdByContact(
        email: contact.contactEmail,
        phone: contact.contactPhone,
      );
      if (userId != null && userId.isNotEmpty) {
        await _firestoreService.updateContactLinkedUserId(contact.id, userId);
        return userId;
      } else {
        _errorMessage =
            'No matching account found for ${contact.contactName}. Check email/phone or ask them to register.';
        notifyListeners();
      }
      return null;
    } catch (e) {
      _errorMessage = 'Failed to open contact location: $e';
      notifyListeners();
      return null;
    }
  }

  String _generateOtp() {
    final random = Random.secure();
    return List.generate(
            AppConstants.otpLength, (_) => random.nextInt(10).toString())
        .join();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    for (final sub in _batterySubscriptions.values) {
      sub.cancel();
    }
    super.dispose();
  }
}
