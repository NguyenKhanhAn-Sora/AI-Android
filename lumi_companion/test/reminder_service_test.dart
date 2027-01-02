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
        'days': [],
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
        () => ReminderIntent.fromJson(jsonEncode({'days': [], ...value})),
        throwsFormatException,
      );
    }
  });

  test('tính lần tiếp theo theo ngày lặp và không bỏ qua tuần mới', () {
    final reminder = ReminderIntent.fromJson(
      jsonEncode({
        'kind': 'set',
        'content': 'uống nước',
        'dateTime': '2027-01-03T08:00',
        'days': [3, 1],
      }),
      now: DateTime(2027, 1, 4, 8),
    ).reminder!;
    expect(reminder.days, [1, 3]);
    expect(reminder.time, DateTime(2027, 1, 6, 8));
    expect(reminder.description, contains('thứ 2, thứ 4'));
    expect(reminder.toPlatformArguments()['days'], [1, 3]);
    expect(
      nextReminderTime([1], 8, 0, DateTime(2027, 1, 4, 8)),
      DateTime(2027, 1, 11, 8),
    );
    expect(
      nextReminderTime([1], 8, 0, DateTime(2027, 1, 4, 7, 59, 30)),
      DateTime(2027, 1, 4, 8),
    );
  });

  test('từ chối lịch lặp thiếu, trùng hoặc không hợp lệ', () {
    for (final days in [
      null,
      [1, 1],
      [0],
      [8],
      ['1'],
    ]) {
      expect(
        () => ReminderIntent.fromJson(
          jsonEncode({
            'kind': 'set',
            'content': 'uống nước',
            'dateTime': '2027-01-03T08:00',
            'days': days,
          }),
        ),
        throwsFormatException,
      );
    }
  });
}
