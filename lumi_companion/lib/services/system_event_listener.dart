import 'package:battery_plus/battery_plus.dart';

import 'battery_service.dart';
import 'time_awareness_service.dart';

enum SystemEvent {
  batteryLow,
  batteryCritical,
  chargingStarted,
  chargingCompleted,
  timeChanged,
  morningGreeting,
  eveningGreeting,
  nightGreeting,
}

class SystemEventListener {
  final BatteryService _batteryService = BatteryService();
  int? _lastBatteryLevel;
  BatteryState? _lastBatteryState;
  DateTime? _lastTime;

  List<SystemEvent> checkSystemEvents({
    required int batteryLevel,
    required BatteryState batteryState,
    required DateTime now,
  }) {
    final events = <SystemEvent>[];
    final previousLevel = _lastBatteryLevel;
    final previousState = _lastBatteryState;
    final previousTime = _lastTime;

    if (_batteryService.isBatteryCritical(batteryLevel) &&
        (previousLevel == null ||
            !_batteryService.isBatteryCritical(previousLevel))) {
      events.add(SystemEvent.batteryCritical);
    } else if (_batteryService.isBatteryLow(batteryLevel) &&
        (previousLevel == null ||
            !_batteryService.isBatteryLow(previousLevel))) {
      events.add(SystemEvent.batteryLow);
    }

    if (previousState != null &&
        previousState != BatteryState.unknown &&
        batteryState != BatteryState.unknown) {
      if (batteryState == BatteryState.full &&
          previousState != BatteryState.full) {
        events.add(SystemEvent.chargingCompleted);
      } else if (batteryState == BatteryState.charging &&
          (previousState == BatteryState.discharging ||
              previousState == BatteryState.connectedNotCharging)) {
        events.add(SystemEvent.chargingStarted);
      }
    }

    if (previousTime != null &&
        (previousTime.year != now.year ||
            previousTime.month != now.month ||
            previousTime.day != now.day ||
            previousTime.hour != now.hour)) {
      events.add(SystemEvent.timeChanged);
      if (now.hour == 6) events.add(SystemEvent.morningGreeting);
      if (now.hour == 18) events.add(SystemEvent.eveningGreeting);
      if (now.hour == 22) events.add(SystemEvent.nightGreeting);
    }

    _lastBatteryLevel = batteryLevel;
    _lastBatteryState = batteryState;
    _lastTime = now;
    return events;
  }

  String getEventMessage(SystemEvent event) {
    switch (event) {
      case SystemEvent.batteryLow:
        return 'Pin yếu rồi! Cậu nhớ sạc nhé. 🔋';
      case SystemEvent.batteryCritical:
        return 'Pin sắp hết rồi! Cậu nên sạc ngay nhé. ⚠️';
      case SystemEvent.chargingStarted:
        return 'Điện thoại đang sạc rồi! 🔌';
      case SystemEvent.chargingCompleted:
        return 'Pin đã đầy rồi! ✨';
      case SystemEvent.timeChanged:
        return 'Đã sang giờ mới. 🕐';
      case SystemEvent.morningGreeting:
      case SystemEvent.eveningGreeting:
      case SystemEvent.nightGreeting:
        return TimeAwarenessService().getGreeting();
    }
  }

  String getEventEmoji(SystemEvent event) {
    switch (event) {
      case SystemEvent.batteryLow:
        return '🔋';
      case SystemEvent.batteryCritical:
        return '⚠️';
      case SystemEvent.chargingStarted:
        return '🔌';
      case SystemEvent.chargingCompleted:
        return '✨';
      case SystemEvent.timeChanged:
        return '🕐';
      case SystemEvent.morningGreeting:
        return '🌅';
      case SystemEvent.eveningGreeting:
        return '🌆';
      case SystemEvent.nightGreeting:
        return '🌙';
    }
  }
}
