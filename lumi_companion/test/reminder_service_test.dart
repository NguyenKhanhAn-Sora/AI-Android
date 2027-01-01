import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/services/reminder_service.dart';

void main() {
  test('đọc lời nhắc và kiểm tra giới hạn thời gian', () {
    final reminder = ReminderIntent.fromJson(
      jsonEncode({
        'kind': 'set',
        'content': '  uống   nước  ',
        'dateTime': '2027-01-03T15:00',
      }),
    ).reminder!;
    expect(reminder.content, 'uống nước');
    expect(reminder.canScheduleAt(DateTime(2027, 1, 3, 14, 58)), isTrue);
    expect(reminder.canScheduleAt(DateTime(2027, 1, 3, 14, 59)), isFalse);
    expect(reminder.canScheduleAt(DateTime(2027, 1, 3, 15, 1)), isFalse);
    expect(reminder.toPlatformArguments(), {
      'content': 'uống nước',
      'triggerAt': DateTime(2027, 1, 3, 15).millisecondsSinceEpoch,
    });
  });

  test('từ chối dữ liệu sai hoặc ngày giờ không tồn tại', () {
    for (final value in [
      {'kind': 'set', 'content': '', 'dateTime': '2027-01-03T15:00'},
      {'kind': 'set', 'content': 'x' * 121, 'dateTime': '2027-01-03T15:00'},
      {'kind': 'set', 'content': 'uống nước', 'dateTime': '2027-02-30T15:00'},
      {'kind': 'set', 'content': 'uống nước', 'dateTime': '2027-01-03T25:00'},
      {'kind': 'set', 'content': 'uống nước', 'dateTime': '2027-01-03T15:00Z'},
      {'kind': 'set', 'content': 'uống nước'},
      {'kind': 'unknown'},
    ]) {
      expect(
        () => ReminderIntent.fromJson(jsonEncode(value)),
        throwsFormatException,
      );
    }
  });
}
