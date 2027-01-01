import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/services/alarm_service.dart';

void main() {
  test('chỉ chấp nhận ngày một lần là lần báo thức tiếp theo', () {
    final request = AlarmIntent.fromJson(
      jsonEncode({
        'kind': 'set',
        'hour': 6,
        'minute': 30,
        'days': [],
        'date': '2027-01-03',
      }),
    );
    final alarm = request.alarm!;
    expect(alarm.canSetAt(DateTime(2027, 1, 2, 20)), isTrue);
    expect(alarm.canSetAt(DateTime(2027, 1, 2, 2)), isFalse);
    expect(alarm.canSetAt(DateTime(2027, 1, 3, 6, 29, 30)), isFalse);
    expect(alarm.description, contains('3/1/2027'));
  });

  test('lịch lặp được sắp thứ và chuyển nguyên vẹn sang Android', () {
    final request = AlarmIntent.fromJson(
      jsonEncode({
        'kind': 'set',
        'hour': 7,
        'minute': 5,
        'days': [7, 1, 3],
        'date': null,
      }),
    );
    expect(request.alarm!.canSetAt(DateTime(2027)), isTrue);
    expect(request.alarm!.toPlatformArguments(), {
      'hour': 7,
      'minute': 5,
      'days': [1, 3, 7],
      'date': null,
    });
    expect(request.alarm!.description, contains('Chủ nhật'));
  });

  test('từ chối giờ, ngày và lịch lặp sai thay vì đặt nhầm', () {
    final invalid = [
      {
        'kind': 'set',
        'hour': 24,
        'minute': 0,
        'days': [],
        'date': '2027-01-03',
      },
      {
        'kind': 'set',
        'hour': 6,
        'minute': 60,
        'days': [],
        'date': '2027-01-03',
      },
      {'kind': 'set', 'hour': 6, 'minute': 0, 'days': [], 'date': '2027-02-30'},
      {
        'kind': 'set',
        'hour': 6,
        'minute': 0,
        'days': [1, 1],
        'date': null,
      },
      {
        'kind': 'set',
        'hour': 6,
        'minute': 0,
        'days': [1],
        'date': '2027-01-03',
      },
      {'kind': 'set', 'hour': 6, 'minute': 0, 'days': [], 'date': null},
    ];
    for (final value in invalid) {
      expect(
        () => AlarmIntent.fromJson(jsonEncode(value)),
        throwsFormatException,
      );
    }
  });
}
