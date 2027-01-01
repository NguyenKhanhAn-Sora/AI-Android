import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';

import '../services/battery_service.dart';
import '../services/time_awareness_service.dart';
import '../services/system_event_listener.dart';

class SystemAwarenessScreen extends StatefulWidget {
  const SystemAwarenessScreen({super.key});

  @override
  State<SystemAwarenessScreen> createState() => _SystemAwarenessScreenState();
}

class _SystemAwarenessScreenState extends State<SystemAwarenessScreen> {
  final BatteryService _batteryService = BatteryService();
  final TimeAwarenessService _timeService = TimeAwarenessService();
  final SystemEventListener _eventListener = SystemEventListener();

  int? _batteryLevel;
  BatteryState _batteryState = BatteryState.unknown;
  String _formattedTime = '';
  String _formattedDate = '';
  List<SystemEvent> _currentEvents = [];
  String? _error;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _formattedTime = _timeService.getFormattedTime();
    _formattedDate = _timeService.getFormattedDate();
    _refreshSystemInfo();
  }

  Future<void> _refreshSystemInfo() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final level = await _batteryService.getBatteryLevel();
      final state = await _batteryService.getBatteryState();
      final events = _eventListener.checkSystemEvents(
        batteryLevel: level,
        batteryState: state,
        now: DateTime.now(),
      );
      if (!mounted) return;
      setState(() {
        _batteryLevel = level;
        _batteryState = state;
        _formattedTime = _timeService.getFormattedTime();
        _formattedDate = _timeService.getFormattedDate();
        _currentEvents = events;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _batteryLevel = null;
        _batteryState = BatteryState.unknown;
        _formattedTime = _timeService.getFormattedTime();
        _formattedDate = _timeService.getFormattedDate();
        _currentEvents = [];
        _error = 'Không thể cập nhật thông tin thiết bị: $error';
      });
    } finally {
      _refreshing = false;
    }
  }

  Color _getBatteryColor() {
    final level = _batteryLevel;
    if (level == null) {
      return Colors.grey;
    } else if (_batteryService.isBatteryCritical(level)) {
      return Colors.red;
    } else if (_batteryService.isBatteryLow(level)) {
      return Colors.orange;
    } else {
      return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông tin thiết bị'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),

            // Battery Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🔋 Pin Điện Thoại',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Battery Level Bar
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Mức pin:'),
                              Text(
                                _batteryLevel == null
                                    ? 'Không rõ'
                                    : '$_batteryLevel%',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: _getBatteryColor(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_batteryLevel != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _batteryLevel! / 100,
                                minHeight: 16,
                                backgroundColor: Colors.grey[300],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _getBatteryColor(),
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          Text(
                            _batteryLevel == null
                                ? 'Không có dữ liệu pin'
                                : _batteryService.getBatteryLevelText(
                                    _batteryLevel!,
                                  ),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      // Charging Status
                      Row(
                        children: [
                          Text(
                            'Trạng thái:',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          const SizedBox(width: 8),
                          Chip(
                            label: Text(
                              _batteryService.getChargingStateText(
                                _batteryState,
                              ),
                            ),
                            backgroundColor:
                                _batteryService.isCharging(_batteryState)
                                ? Colors.green[100]
                                : Colors.grey[100],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_batteryState == BatteryState.charging)
                        Row(
                          children: [
                            const Icon(Icons.bolt, color: Colors.orange),
                            const SizedBox(width: 8),
                            const Text('Đang sạc...'),
                          ],
                        )
                      else if (_batteryState == BatteryState.discharging)
                        Row(
                          children: [
                            const Icon(Icons.battery_charging_full_rounded),
                            const SizedBox(width: 8),
                            const Text('Chưa sạc'),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Time Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🕐 Thời Gian',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _formattedTime,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _formattedDate,
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 16),
                      Chip(
                        label: Text(_timeService.getTimeOfDay()),
                        backgroundColor: Colors.blue[100],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Time-based Greetings
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '💬 Lời Chào Theo Giờ',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.purple[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.purple[200]!),
                        ),
                        child: Text(
                          _timeService.getGreeting(),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // System Events
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '⚡ Sự Kiện Hệ Thống',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_currentEvents.isEmpty)
                        Text(
                          'Không có sự kiện nào hiện tại',
                          style: TextStyle(color: Colors.grey[600]),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _currentEvents.length,
                          itemBuilder: (context, index) {
                            final event = _currentEvents[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange[50],
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.orange[200]!,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      _eventListener.getEventEmoji(event),
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _eventListener.getEventMessage(event),
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Test Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Kiểm Tra Thông Tin',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _refreshSystemInfo,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Cập Nhật Thông Tin'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Pin: ${_batteryLevel == null ? "không rõ" : "$_batteryLevel%"} | '
                            'Sạc: ${_batteryService.getChargingStateText(_batteryState)}',
                          ),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    },
                    icon: const Icon(Icons.info),
                    label: const Text('Hiển Thị Thông Tin'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
