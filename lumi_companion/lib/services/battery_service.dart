import 'package:battery_plus/battery_plus.dart';

class BatteryService {
  static final BatteryService _instance = BatteryService._internal();

  factory BatteryService() {
    return _instance;
  }

  BatteryService._internal();

  final Battery _battery = Battery();

  Future<int> getBatteryLevel() async {
    final level = await _battery.batteryLevel.timeout(
      const Duration(seconds: 5),
    );
    if (level < 0 || level > 100) {
      throw StateError('Mức pin không hợp lệ: $level');
    }
    return level;
  }

  Future<BatteryState> getBatteryState() async {
    return _battery.batteryState.timeout(const Duration(seconds: 5));
  }

  bool isBatteryLow(int level) {
    return level >= 0 && level <= 20;
  }

  bool isBatteryCritical(int level) {
    return level >= 0 && level <= 5;
  }

  bool isCharging(BatteryState state) {
    return state == BatteryState.charging || state == BatteryState.full;
  }

  String getBatteryLevelText(int level) {
    if (level < 0) return 'Không thể đọc';
    if (level == 100) return 'Đầy';
    if (level >= 80) return 'Rất tốt';
    if (level >= 50) return 'Tốt';
    if (level >= 20) return 'Yếu';
    if (level >= 5) return 'Rất yếu';
    return 'Sắp hết';
  }

  String getChargingStateText(BatteryState state) {
    switch (state) {
      case BatteryState.charging:
        return 'Đang sạc';
      case BatteryState.discharging:
        return 'Chưa sạc';
      case BatteryState.connectedNotCharging:
        return 'Đã cắm nguồn nhưng không sạc';
      case BatteryState.full:
        return 'Đầy rồi';
      case BatteryState.unknown:
        return 'Không rõ';
    }
  }
}
