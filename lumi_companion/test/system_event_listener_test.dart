import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/services/battery_service.dart';
import 'package:lumi_companion/services/system_event_listener.dart';

void main() {
  final time = DateTime(2027, 1, 1, 17, 59);

  test('cảnh báo pin theo ngưỡng, không lặp lại và nhận biết 0%', () {
    final listener = SystemEventListener();
    List<SystemEvent> check(int level) => listener.checkSystemEvents(
      batteryLevel: level,
      batteryState: BatteryState.discharging,
      now: time,
    );

    expect(check(21), isEmpty);
    expect(check(20), [SystemEvent.batteryLow]);
    expect(check(19), isEmpty);
    expect(check(5), [SystemEvent.batteryCritical]);
    expect(check(0), isEmpty);
    expect(BatteryService().isBatteryCritical(0), isTrue);
    expect(check(30), isEmpty);
    expect(check(0), [SystemEvent.batteryCritical]);
  });

  test('khởi đầu ở pin nguy cấp chỉ cảnh báo một lần', () {
    final listener = SystemEventListener();
    expect(
      listener.checkSystemEvents(
        batteryLevel: 3,
        batteryState: BatteryState.full,
        now: time,
      ),
      [SystemEvent.batteryCritical],
    );
  });

  test(
    'phân biệt bắt đầu sạc và sạc đầy, không báo khi trạng thái chưa rõ',
    () {
      final listener = SystemEventListener();
      List<SystemEvent> check(BatteryState state) => listener.checkSystemEvents(
        batteryLevel: 80,
        batteryState: state,
        now: time,
      );

      expect(check(BatteryState.unknown), isEmpty);
      expect(check(BatteryState.discharging), isEmpty);
      expect(check(BatteryState.charging), [SystemEvent.chargingStarted]);
      expect(check(BatteryState.charging), isEmpty);
      expect(check(BatteryState.full), [SystemEvent.chargingCompleted]);
      expect(check(BatteryState.full), isEmpty);
      expect(check(BatteryState.connectedNotCharging), isEmpty);
      expect(check(BatteryState.charging), [SystemEvent.chargingStarted]);
    },
  );

  test('đổi giờ chỉ phát một lời chào và mỗi màn hình theo dõi độc lập', () {
    final first = SystemEventListener();
    final second = SystemEventListener();
    List<SystemEvent> check(SystemEventListener listener, DateTime now) =>
        listener.checkSystemEvents(
          batteryLevel: 50,
          batteryState: BatteryState.discharging,
          now: now,
        );

    expect(check(first, time), isEmpty);
    expect(check(second, time), isEmpty);
    final evening = time.add(const Duration(minutes: 1));
    expect(check(first, evening), [
      SystemEvent.timeChanged,
      SystemEvent.eveningGreeting,
    ]);
    expect(check(second, evening), [
      SystemEvent.timeChanged,
      SystemEvent.eveningGreeting,
    ]);
    expect(check(first, evening.add(const Duration(minutes: 1))), isEmpty);
  });
}
