import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/widgets/reminder_list_screen.dart';
import 'package:permission_handler/permission_handler.dart';

class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key});

  @override
  State<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends State<ReminderSettings>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.example.lumi_companion/overlay');
  ({
    bool quiet,
    bool exact,
    bool notifications,
    int pending,
    int due,
    String error,
  })?
  _status;
  bool _busy = false;
  String? _error;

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
    try {
      final value = await _channel.invokeMethod<Object?>('getReminderStatus');
      if (value is! Map ||
          value['quiet'] is! bool ||
          value['exact'] is! bool ||
          value['notifications'] is! bool ||
          value['pending'] is! int ||
          value['due'] is! int ||
          value['error'] is! String) {
        throw const FormatException('Không nhận được trạng thái nhắc việc.');
      }
      if (!mounted) return;
      setState(() {
        _status = (
          quiet: value['quiet'] as bool,
          exact: value['exact'] as bool,
          notifications: value['notifications'] as bool,
          pending: value['pending'] as int,
          due: value['due'] as int,
          error: value['error'] as String,
        );
        _error = null;
      });
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted) {
        setState(() => _error = 'Không tìm thấy chức năng nhắc việc.');
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _setQuiet(bool value) async {
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod<void>('setReminderQuiet', value);
      await _refresh();
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted) setState(() => _error = 'Không thể đổi chế độ nhắc việc.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _configurePermissions() async {
    final status = _status;
    if (status == null) {
      await _refresh();
      return;
    }
    setState(() => _busy = true);
    try {
      var notification = await Permission.notification.status;
      if (!notification.isGranted) {
        notification = await Permission.notification.request();
      }
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      if (_error != null) return;
      final current = _status;
      if (!notification.isGranted || current?.notifications == false) {
        await _channel.invokeMethod<void>('openReminderNotificationSettings');
      } else if (current?.exact == false) {
        await _channel.invokeMethod<void>('openReminderExactSettings');
      }
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted) setState(() => _error = 'Không thể mở cài đặt nhắc việc.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openReminders() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ReminderListScreen()));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final needsPermission =
        status != null && (!status.exact || !status.notifications);
    final message =
        _error ??
        (status == null
            ? 'Đang kiểm tra nhắc việc...'
            : status.error.isNotEmpty
            ? status.error
            : status.due > 0
            ? 'Có ${status.due} lời nhắc chưa hiển thị. Hãy bật thông báo.'
            : needsPermission
            ? 'Cần bật thông báo và quyền nhắc đúng giờ.'
            : 'Có ${status.pending} lời nhắc đang chờ.');
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Nhắc việc yên lặng'),
          subtitle: Text(
            status?.quiet == true
                ? 'Kênh yên lặng, không yêu cầu âm thanh hoặc thông báo nổi.'
                : 'Thông báo dùng âm thanh mặc định của điện thoại.',
          ),
          value: status?.quiet ?? false,
          onChanged: _busy || status == null ? null : _setQuiet,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(message, textAlign: TextAlign.center),
        ),
        if (needsPermission || (status == null && _error != null))
          TextButton(
            onPressed: _busy ? null : _configurePermissions,
            child: Text(
              status == null
                  ? 'Thử lại nhắc việc'
                  : 'Thiết lập quyền nhắc việc',
            ),
          ),
        TextButton.icon(
          onPressed: _openReminders,
          icon: const Icon(Icons.list_alt),
          label: const Text('Xem lời nhắc'),
        ),
      ],
    );
  }
}
