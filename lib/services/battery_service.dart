import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';

class BatteryService {
  static final BatteryService _instance = BatteryService._internal();
  factory BatteryService() => _instance;
  BatteryService._internal();

  final Battery _battery = Battery();

  /// Get current battery level (0–100)
  Future<int> getBatteryLevel() async {
    try {
      return await _battery.batteryLevel;
    } catch (e) {
      debugPrint('[BatteryService] Error reading battery: $e');
      return 100;
    }
  }

  /// Get battery state (charging, discharging, full, unknown)
  Future<BatteryState> getBatteryState() async {
    try {
      return await _battery.batteryState;
    } catch (e) {
      return BatteryState.unknown;
    }
  }

  /// Stream of battery state changes
  Stream<BatteryState> get batteryStateStream => _battery.onBatteryStateChanged;

  /// Check if battery is charging
  Future<bool> isCharging() async {
    final state = await getBatteryState();
    return state == BatteryState.charging || state == BatteryState.full;
  }

  /// Check if battery level is critical (≤ threshold)
  Future<bool> isBatteryCritical({int threshold = 15}) async {
    final level = await getBatteryLevel();
    return level <= threshold;
  }
}
