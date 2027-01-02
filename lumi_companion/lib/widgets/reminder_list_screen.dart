import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/services/reminder_service.dart';

enum _ReminderFrequency { once, daily, weekly }

class _Reminder {
  const _Reminder(
    this.id,
    this.content,
    this.time,
    this.state,
    this.days,
    this.parentId,
  );

  final int id;
  final String content;
  final DateTime time;
  final String state;
  final List<int> days;
  final int parentId;

  factory _Reminder.fromPlatform(Object? value) {
    if (value is! Map ||
        value['id'] is! int ||
        (value['id'] as int) <= 0 ||
        value['content'] is! String ||
        value['triggerAt'] is! int ||
        !{'scheduled', 'due', 'delivered'}.contains(value['state']) ||
        value['days'] is! List ||
        (value['days'] as List).any(
          (day) => day is! int || day < 1 || day > 7,
        ) ||
        value['parentId'] is! int) {
      throw const FormatException('Dữ liệu lời nhắc không hợp lệ.');
    }
    try {
      return _Reminder(
        value['id'] as int,
        value['content'] as String,
        DateTime.fromMillisecondsSinceEpoch(value['triggerAt'] as int),
        value['state'] as String,
        (value['days'] as List).cast<int>(),
        value['parentId'] as int,
      );
    } on ArgumentError {
      throw const FormatException('Thời gian lời nhắc không hợp lệ.');
    }
  }

  String get description {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final status = switch (state) {
      'scheduled' => 'Đang chờ',
      'due' => 'Chưa hiển thị',
      'delivered' => 'Đã thông báo',
      _ => throw StateError('Trạng thái lời nhắc không hợp lệ.'),
    };
    final frequency = parentId != 0
        ? 'Lượt nhắc lặp'
        : days.isEmpty
        ? 'Một lần'
        : days.length == 7
        ? 'Mỗi ngày'
        : days.map((day) => day == 7 ? 'CN' : 'T${day + 1}').join(', ');
    return '$hour:$minute · ${time.day}/${time.month}/${time.year} · $status · $frequency';
  }
}

class ReminderListScreen extends StatefulWidget {
  const ReminderListScreen({super.key});

  @override
  State<ReminderListScreen> createState() => _ReminderListScreenState();
}

class _ReminderListScreenState extends State<ReminderListScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.example.lumi_companion/overlay');
  List<_Reminder>? _reminders;
  String? _error;
  bool _busy = false;
  bool _dialogOpen = false;
  bool _refreshAfterDialog = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_dialogOpen) {
        _refreshAfterDialog = true;
      } else if (!_busy) {
        _refresh();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _load();
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted)
        setState(() => _error = 'Không tìm thấy chức năng nhắc việc.');
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() async {
    final data = await _channel.invokeMethod<Object?>('listReminders');
    if (data is! List) {
      throw const FormatException('Không nhận được danh sách lời nhắc.');
    }
    final reminders = data.map(_Reminder.fromPlatform).toList();
    if (mounted) setState(() => _reminders = reminders);
  }

  Future<void> _confirmDelete(_Reminder reminder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lời nhắc?'),
        content: Text(
          reminder.parentId == 0
              ? 'Xóa lời nhắc “${reminder.content}” và các lượt nhắc liên quan?'
              : 'Xóa lượt nhắc “${reminder.content}”?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _channel.invokeMethod<void>('deleteReminder', reminder.id);
      await _load();
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted) setState(() => _error = 'Không thể xóa lời nhắc.');
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openReminderEditor(_Reminder? reminder) async {
    final now = DateTime.now();
    final initialTime =
        reminder?.time ??
        DateTime(now.year, now.month, now.day, now.hour, now.minute + 10);
    var date = initialTime;
    var time = TimeOfDay.fromDateTime(initialTime);
    final days = reminder?.days.toSet() ?? <int>{};
    var content = reminder?.content ?? '';
    var saving = false;
    var partiallySaved = false;
    var frequency = days.isEmpty
        ? _ReminderFrequency.once
        : days.length == 7
        ? _ReminderFrequency.daily
        : _ReminderFrequency.weekly;
    String? validation;
    _dialogOpen = true;
    final data = await showDialog<Map<String, Object>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(reminder == null ? 'Tạo lời nhắc' : 'Chỉnh sửa lời nhắc'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: content,
                  autofocus: reminder == null,
                  enabled: !saving,
                  maxLength: 120,
                  maxLines: 1,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung lời nhắc',
                  ),
                  onChanged: saving
                      ? null
                      : (value) {
                          content = value;
                          if (validation != null) {
                            update(() => validation = null);
                          }
                        },
                ),
                DropdownButtonFormField<_ReminderFrequency>(
                  initialValue: frequency,
                  decoration: const InputDecoration(labelText: 'Tần suất'),
                  items: const [
                    DropdownMenuItem(
                      value: _ReminderFrequency.once,
                      child: Text('Một lần'),
                    ),
                    DropdownMenuItem(
                      value: _ReminderFrequency.daily,
                      child: Text('Mỗi ngày'),
                    ),
                    DropdownMenuItem(
                      value: _ReminderFrequency.weekly,
                      child: Text('Chọn các thứ trong tuần'),
                    ),
                  ],
                  onChanged: saving
                      ? null
                      : (value) {
                          if (value != null) {
                            update(() {
                              frequency = value;
                              validation = null;
                            });
                          }
                        },
                ),
                if (frequency == _ReminderFrequency.once)
                  TextButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final chosen = await showDatePicker(
                              context: context,
                              initialDate:
                                  DateUtils.dateOnly(
                                    date,
                                  ).isBefore(DateUtils.dateOnly(DateTime.now()))
                                  ? DateTime.now()
                                  : date,
                              firstDate: DateTime(
                                DateTime.now().year,
                                DateTime.now().month,
                                DateTime.now().day,
                              ),
                              lastDate: date.year > DateTime.now().year + 10
                                  ? DateTime(date.year, 12, 31)
                                  : DateTime(DateTime.now().year + 10, 12, 31),
                            );
                            if (chosen != null) update(() => date = chosen);
                          },
                    child: Text('Ngày ${date.day}/${date.month}/${date.year}'),
                  ),
                TextButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final chosen = await showTimePicker(
                            context: context,
                            initialTime: time,
                          );
                          if (chosen != null) update(() => time = chosen);
                        },
                  child: Text(
                    'Giờ ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                  ),
                ),
                if (frequency == _ReminderFrequency.weekly)
                  Wrap(
                    spacing: 4,
                    children: List.generate(7, (index) {
                      final day = index + 1;
                      return FilterChip(
                        label: Text(day == 7 ? 'CN' : 'T${day + 1}'),
                        showCheckmark: false,
                        selected: days.contains(day),
                        onSelected: saving
                            ? null
                            : (selected) => update(() {
                                if (selected) {
                                  days.add(day);
                                } else {
                                  days.remove(day);
                                }
                                validation = null;
                              }),
                      );
                    }),
                  ),
                if (reminder != null && reminder.days.isNotEmpty)
                  const Text(
                    'Thay đổi áp dụng cho lịch tiếp theo; các lượt đã nhắc hoặc đang hoãn giữ nội dung cũ.',
                  ),
                if (validation != null) Text(validation!),
              ],
            ),
          ),
          actions: [
            PopScope(
              canPop: !saving,
              child: TextButton(
                onPressed: saving ? null : () => Navigator.pop(context),
                child: Text(partiallySaved ? 'Đóng' : 'Hủy'),
              ),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      final cleanContent = content.trim().replaceAll(
                        RegExp(r'\s+'),
                        ' ',
                      );
                      if (cleanContent.isEmpty || cleanContent.length > 120) {
                        update(
                          () => validation =
                              'Nhập nội dung lời nhắc, tối đa 120 ký tự.',
                        );
                        return;
                      }
                      if (frequency == _ReminderFrequency.weekly &&
                          days.isEmpty) {
                        update(() => validation = 'Chọn ít nhất một ngày lặp.');
                        return;
                      }
                      final sorted = switch (frequency) {
                        _ReminderFrequency.once => <int>[],
                        _ReminderFrequency.daily => [1, 2, 3, 4, 5, 6, 7],
                        _ReminderFrequency.weekly => days.toList()..sort(),
                      };
                      final originalDays = reminder?.days.toSet() ?? <int>{};
                      final scheduleChanged =
                          reminder == null ||
                          sorted.length != originalDays.length ||
                          !sorted.every(originalDays.contains) ||
                          time.hour != initialTime.hour ||
                          time.minute != initialTime.minute ||
                          (sorted.isEmpty &&
                              !DateUtils.isSameDay(date, initialTime));
                      if (reminder != null &&
                          !scheduleChanged &&
                          cleanContent == reminder.content) {
                        Navigator.pop(context);
                        return;
                      }
                      final now = DateTime.now();
                      DateTime? target;
                      if (scheduleChanged) {
                        try {
                          target = sorted.isEmpty
                              ? DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                  time.hour,
                                  time.minute,
                                )
                              : nextReminderTime(
                                  sorted,
                                  time.hour,
                                  time.minute,
                                  now,
                                );
                        } on FormatException catch (error) {
                          update(() => validation = error.message);
                          return;
                        }
                        if (sorted.isEmpty &&
                            (target.day != date.day ||
                                target.month != date.month ||
                                target.year != date.year ||
                                target.hour != time.hour ||
                                target.minute != time.minute)) {
                          update(
                            () =>
                                validation = 'Thời gian đã chọn không tồn tại.',
                          );
                          return;
                        }
                        if (!target.isAfter(
                          now.add(const Duration(minutes: 1)),
                        )) {
                          update(
                            () => validation =
                                'Giờ nhắc phải cách hiện tại hơn một phút.',
                          );
                          return;
                        }
                      }
                      final args = <String, Object>{
                        'content': cleanContent,
                        if (reminder != null) 'id': reminder.id,
                        if (reminder != null)
                          'scheduleChanged': scheduleChanged,
                        if (target != null)
                          'triggerAt': target.millisecondsSinceEpoch,
                        if (scheduleChanged) 'days': sorted,
                      };
                      update(() {
                        saving = true;
                        validation = null;
                      });
                      try {
                        await _channel.invokeMethod<void>(
                          reminder == null ? 'createReminder' : 'editReminder',
                          args,
                        );
                        if (context.mounted) {
                          Navigator.pop(context, {'saved': true});
                        }
                      } on PlatformException catch (error) {
                        if (context.mounted) {
                          update(() {
                            if (error.code == 'REMINDER_NOTIFICATION_UPDATE') {
                              partiallySaved = true;
                              _refreshAfterDialog = true;
                            }
                            validation = error.message ?? error.code;
                          });
                        }
                      } on MissingPluginException {
                        if (context.mounted) {
                          update(
                            () => validation =
                                'Không tìm thấy chức năng nhắc việc.',
                          );
                        }
                      } finally {
                        if (context.mounted) update(() => saving = false);
                      }
                    },
              child: Text(saving ? 'Đang lưu...' : 'Lưu'),
            ),
          ],
        ),
      ),
    );
    _dialogOpen = false;
    final refreshAfterDialog = _refreshAfterDialog;
    _refreshAfterDialog = false;
    if (!mounted || _busy) return;
    if (data == null) {
      if (refreshAfterDialog) await _refresh();
      return;
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final reminders = _reminders;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lời nhắc của Lumi'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _refresh,
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : () => _openReminderEditor(null),
        icon: const Icon(Icons.add),
        label: const Text('Tạo lời nhắc'),
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: reminders == null
                ? Center(
                    child: Text(
                      _error == null
                          ? 'Đang tải lời nhắc...'
                          : 'Hãy thử làm mới.',
                    ),
                  )
                : reminders.isEmpty
                ? const Center(child: Text('Chưa có lời nhắc nào.'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: reminders.length,
                    itemBuilder: (context, index) {
                      final reminder = reminders[index];
                      return ListTile(
                        title: Text(reminder.content),
                        subtitle: Text(reminder.description),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (reminder.parentId == 0)
                              IconButton(
                                tooltip: 'Chỉnh sửa lời nhắc',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: _busy
                                    ? null
                                    : () => _openReminderEditor(reminder),
                              ),
                            IconButton(
                              tooltip: 'Xóa lời nhắc',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: _busy
                                  ? null
                                  : () => _confirmDelete(reminder),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
