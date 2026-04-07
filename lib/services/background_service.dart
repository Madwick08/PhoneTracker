import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/location_model.dart';
import '../firebase_options.dart';

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // Only available for flutter 3.0.0 and later
  DartPluginRegistrant.ensureInitialized();

  // Initialize Firebase in the background isolate
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('[BackgroundService] Firebase already initialized');
  }

  // Handle service state commands
  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  service.on('setLostMode').listen((event) async {
    final prefs = await SharedPreferences.getInstance();
    bool isLostMode = event?['isLostMode'] as bool? ?? false;
    await prefs.setBool(AppConstants.prefLostModeActive, isLostMode);
    
    if (service is AndroidServiceInstance) {
      if (isLostMode) {
        service.setForegroundNotificationInfo(
          title: '🚨 Lost Mode Active',
          content: 'Continuous real-time tracking is ON',
        );
      } else {
        service.setForegroundNotificationInfo(
          title: 'PhoneTracker is protected',
          content: 'Smart background tracking is ON',
        );
      }
    }
  });

  int tickCounter = 0;

  Timer.periodic(const Duration(seconds: 5), (timer) async {
    tickCounter++;
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(AppConstants.prefUserId);
    final isLostMode = prefs.getBool(AppConstants.prefLostModeActive) ?? false;

    if (userId == null) return;

    // Removed the arbitrary 2-minute delay check. It now safely updates every single tick.
    
    try {
      final hasPermission = await Geolocator.isLocationServiceEnabled();
      if (!hasPermission) return;

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: isLostMode ? LocationAccuracy.best : LocationAccuracy.high,
          timeLimit: const Duration(seconds: 4),
        );
      } catch (e) {
        debugPrint('[BackgroundService] High-accuracy GPS failed, falling back to Last Known Position: $e');
        position = await Geolocator.getLastKnownPosition();
      }

      final battery = Battery();
      final batteryLevel = await battery.batteryLevel;
      final db = FirebaseFirestore.instance;

      // UNCONDITIONALLY update battery level in user's profile every 5 seconds
      // This guarantees the battery shown on the dashboard is always live!
      await db.collection(AppConstants.usersCollection).doc(userId).update({
        'batteryLevel': batteryLevel,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Battery alert threshold logic
      if (batteryLevel <= AppConstants.batteryAlertThreshold && tickCounter % 20 == 0) {
         await _triggerBatteryAlert(userId, position ?? Position(longitude: 0, latitude: 0, timestamp: DateTime.now(), accuracy: 0, altitude: 0, altitudeAccuracy: 0, heading: 0, headingAccuracy: 0, speed: 0, speedAccuracy: 0), batteryLevel);
      }

      if (position == null) {
        debugPrint('[BackgroundService] No location available, battery only uploaded.');
        return;
      }

      final locationModel = LocationModel(
        id: '',
        userId: userId,
        latitude: position.latitude,
        longitude: position.longitude,
        batteryLevel: batteryLevel,
        accuracy: position.accuracy,
        altitude: position.altitude,
        speed: position.speed,
        timestamp: DateTime.now(),
        isLostMode: isLostMode,
      );

      // Update location history
      await db
          .collection(AppConstants.locationsCollection)
          .doc(userId)
          .collection('history')
          .add(locationModel.toFirestore());

      // Update user document lastKnownLocation
      await db.collection(AppConstants.usersCollection).doc(userId).update({
        'lastKnownLocation': {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'batteryLevel': batteryLevel,
          'timestamp': Timestamp.fromDate(DateTime.now()),
          'accuracy': position.accuracy,
        },
      });

      // Battery alert threshold logic was moved up

    } catch (e) {
      debugPrint('[BackgroundService] Location update failed: $e');
    }
    
    // Check for pending incoming Lost Mode alerts
    await _checkLostModeAlerts(userId, FirebaseFirestore.instance);
  });
}

Future<void> _checkLostModeAlerts(String userId, FirebaseFirestore db) async {
  try {
    final snapshot = await db
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('type', isEqualTo: AppConstants.notifTypeLostMode)
        .where('isRead', isEqualTo: false)
        .get();

    if (snapshot.docs.isEmpty) return;

    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    for (var doc in snapshot.docs) {
      final notifData = doc.data();
      final title = notifData['title'] ?? '🚨 Phone Lost Alert';
      final body = notifData['message'] ?? 'Someone reported their phone as lost.';

      // Show high priority push notification directly from background execution
      await flutterLocalNotificationsPlugin.show(
        id: doc.id.hashCode,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'phone_tracker_alerts',
            'Emergency Alerts',
            channelDescription: 'High priority alerts for lost mode',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            enableVibration: true,
            playSound: true,
            fullScreenIntent: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );

      // Mark as read so we don't spam the notification again
      await db
          .collection(AppConstants.notificationsCollection)
          .doc(doc.id)
          .update({'isRead': true});
    }
  } catch (e) {
    debugPrint('[BackgroundService] Check alerts failed: $e');
  }
}

Future<void> _triggerBatteryAlert(String userId, Position position, int level) async {
  final db = FirebaseFirestore.instance;
  await db.collection(AppConstants.notificationsCollection).add({
    'userId': userId,
    'title': '🔋 Battery Low Alert',
    'message': 'Battery is low ($level%). Last known location has been captured.',
    'type': AppConstants.notifTypeBatteryAlert,
    'latitude': position.latitude,
    'longitude': position.longitude,
    'batteryLevel': level,
    'isRead': false,
    'timestamp': Timestamp.fromDate(DateTime.now()),
  });
}

class BackgroundService {
  static final BackgroundService _instance = BackgroundService._internal();
  factory BackgroundService() => _instance;
  BackgroundService._internal();

  final service = FlutterBackgroundService();

  Future<void> initialize() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'phone_tracker_foreground', 
      'Background Tracking', 
      description: 'Used for continuous location tracking',
      importance: Importance.low, 
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    if (defaultTargetPlatform == TargetPlatform.android) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'phone_tracker_foreground',
        initialNotificationTitle: 'PhoneTracker is protected',
        initialNotificationContent: 'Smart background tracking is ON',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
      ),
    );
  }

  Future<void> startLocationUpdates(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefUserId, userId);
    await prefs.setBool(AppConstants.prefLostModeActive, false);
    
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    } else {
      service.invoke('setLostMode', {'isLostMode': false});
    }
    debugPrint('[BackgroundService] Location updates started via Foreground Service');
  }

  Future<void> startLostModeUpdates(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefUserId, userId);
    await prefs.setBool(AppConstants.prefLostModeActive, true);
    
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
    // Inform the background isolate to switch to faster lost mode
    service.invoke('setLostMode', {'isLostMode': true});
    debugPrint('[BackgroundService] Lost mode updates started via Foreground Service');
  }

  Future<void> stopLostModeUpdates(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefLostModeActive, false);
    
    service.invoke('setLostMode', {'isLostMode': false});
    debugPrint('[BackgroundService] Lost mode stopped via Foreground Service');
  }

  Future<void> cancelAll() async {
    service.invoke('stopService');
    debugPrint('[BackgroundService] Foreground Service stopped');
  }
}
