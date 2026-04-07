import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../services/background_service.dart';
import '../services/fcm_service.dart';
import '../models/notification_model.dart';
import '../core/constants/app_constants.dart';

class LostModeProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final BackgroundService _backgroundService = BackgroundService();
  final FcmService _fcmService = FcmService();

  bool _isLostMode = false;
  bool _isAlarmActive = false;
  bool _isLoading = false;
  String? _lockMessage =
      'This phone is lost. Please contact the owner.';

  bool get isLostMode => _isLostMode;
  bool get isAlarmActive => _isAlarmActive;
  bool get isLoading => _isLoading;
  String? get lockMessage => _lockMessage;

  void setInitialState(bool isLostMode) {
    _isLostMode = isLostMode;
    notifyListeners();
  }

  /// Activate Lost Mode
  Future<void> activateLostMode({
    required String userId,
    required double latitude,
    required double longitude,
    int batteryLevel = 100,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Update Firestore
      await _firestoreService.setLostMode(userId, true);

      // Add notification
      await _firestoreService.addNotification(NotificationModel(
        id: '',
        userId: userId,
        title: '🚨 Lost Mode Activated',
        message:
            'Lost Mode has been activated. Live location tracking is now enabled.',
        type: AppConstants.notifTypeLostMode,
        latitude: latitude,
        longitude: longitude,
        batteryLevel: batteryLevel,
        timestamp: DateTime.now(),
      ));

      // Start fast location updates
      await _backgroundService.startLostModeUpdates(userId);

      _isLostMode = true;
      notifyListeners();

      // Show local notification
      await _fcmService.showNotification(
        title: '🚨 Lost Mode Active',
        body: 'Your phone is now in Lost Mode. Trusted contacts are being notified.',
      );
    } catch (e) {
      debugPrint('[LostModeProvider] Activate error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deactivate Lost Mode
  Future<void> deactivateLostMode(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _firestoreService.setLostMode(userId, false);
      await _backgroundService.stopLostModeUpdates(userId);

      _isLostMode = false;
      _isAlarmActive = false;
      notifyListeners();
    } catch (e) {
      debugPrint('[LostModeProvider] Deactivate error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleAlarm() {
    _isAlarmActive = !_isAlarmActive;
    notifyListeners();
  }

  void setLockMessage(String message) {
    _lockMessage = message;
    notifyListeners();
  }
}
