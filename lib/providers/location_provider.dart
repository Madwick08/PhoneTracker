import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';
import '../services/firestore_service.dart';
import '../services/battery_service.dart';
import '../models/location_model.dart';

class LocationProvider extends ChangeNotifier {
  final LocationService _locationService = LocationService();
  final FirestoreService _firestoreService = FirestoreService();
  final BatteryService _batteryService = BatteryService();

  Position? _currentPosition;
  List<LocationModel> _locationHistory = [];
  LocationModel? _latestLocation;
  bool _isTracking = false;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<Position>? _positionSubscription;
  StreamSubscription<LocationModel?>? _firestoreSubscription;

  Position? get currentPosition => _currentPosition;
  List<LocationModel> get locationHistory => _locationHistory;
  LocationModel? get latestLocation => _latestLocation;
  bool get isTracking => _isTracking;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Fetch current device GPS position and upload to Firestore
  Future<LocationModel?> fetchAndUploadCurrentLocation(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final position = await _locationService.getCurrentPosition();
      if (position == null) {
        _errorMessage = 'Could not get location. Check GPS permissions.';
        return null;
      }
      _currentPosition = position;

      final batteryLevel = await _batteryService.getBatteryLevel();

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
      );

      final uploaded = await _firestoreService.uploadLocation(locationModel);
      _latestLocation = uploaded;
      notifyListeners();
      return uploaded;
    } catch (e) {
      _errorMessage = 'Failed to get location: $e';
      debugPrint('[LocationProvider] Error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Start live location tracking for map screen
  void startLiveTracking(String userId) {
    if (_isTracking) return;
    _isTracking = true;
    notifyListeners();

    _positionSubscription = _locationService
        .getPositionStream(distanceFilter: 15)
        .listen((position) {
      _currentPosition = position;
      notifyListeners();
    });

    // Listen to Firestore for remote user's location (trusted contact tracking)
    _firestoreSubscription =
        _firestoreService.latestLocationStream(userId).listen((location) {
      _latestLocation = location;
      notifyListeners();
    });
  }

  /// Stop live tracking and clear contact location state so the dashboard
  /// is never left showing a contact's data instead of the owner's.
  void stopLiveTracking() {
    _positionSubscription?.cancel();
    _firestoreSubscription?.cancel();
    _isTracking = false;
    _latestLocation = null;   // ← clear so dashboard re-reads own data
    _locationHistory = [];
    notifyListeners();
  }

  /// Load location history
  Future<void> loadLocationHistory(String userId) async {
    try {
      _locationHistory = await _firestoreService.getLocationHistory(userId);
      notifyListeners();
    } catch (e) {
      debugPrint('[LocationProvider] History load error: $e');
    }
  }

  /// Subscribe to another user's (the lost phone) location stream
  void subscribeToUserLocation(String userId) {
    _firestoreSubscription?.cancel();
    _firestoreSubscription =
        _firestoreService.latestLocationStream(userId).listen((location) {
      _latestLocation = location;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _firestoreSubscription?.cancel();
    super.dispose();
  }
}
