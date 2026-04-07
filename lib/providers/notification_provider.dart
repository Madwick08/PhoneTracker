import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  StreamSubscription<List<NotificationModel>>? _subscription;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get hasUnread => unreadCount > 0;

  void subscribeToNotifications(String userId) {
    _subscription?.cancel();
    _subscription =
        _firestoreService.notificationsStream(userId).listen((notifications) {
      _notifications = notifications;
      notifyListeners();
    });
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestoreService.markNotificationRead(notificationId);
    } catch (e) {
      debugPrint('[NotificationProvider] Mark read error: $e');
    }
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      await _firestoreService.markAllNotificationsRead(userId);
    } catch (e) {
      debugPrint('[NotificationProvider] Mark all read error: $e');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
