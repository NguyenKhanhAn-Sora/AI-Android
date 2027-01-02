import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _Reminder {
  const _Reminder(this.id, this.content, this.time, this.state);

  final int id;
  final String content;
  final DateTime time;
  final String state;

  factory _Reminder.fromPlatform(Object? value) {
    if (value is! Map ||
        value['id'] is! int ||
        (value['id'] as int) <= 0 ||
        value['content'] is! String ||
        value['triggerAt'] is! int ||
        !{'scheduled', 'due', 'delivered'}.contains(value['state'])) {
      throw const FormatException('Dữ liệu lời nhắc không hợp lệ.');
    }
    try {
      return _Reminder(
        value['id'] as int,
        value['content'] as String,
        DateTime.fromMillisecondsSinceEpoch(value['triggerAt'] as int),
        value['state'] as String,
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
    return '$hour:$minute · ${time.day}/${time.month}/${time.year} · $status';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) _refresh();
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
        content: Text('Xóa lời nhắc “${reminder.content}”?'),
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
                    itemCount: reminders.length,
                    itemBuilder: (context, index) {
                      final reminder = reminders[index];
                      return ListTile(
                        title: Text(reminder.content),
                        subtitle: Text(reminder.description),
                        trailing: IconButton(
                          tooltip: 'Xóa lời nhắc',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _busy
                              ? null
                              : () => _confirmDelete(reminder),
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
