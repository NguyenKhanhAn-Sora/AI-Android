import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/screens/chat_screen.dart';
import 'package:lumi_companion/screens/setup_screen.dart';
import 'package:lumi_companion/screens/floating_overlay_screen.dart';
import 'package:lumi_companion/screens/emotion_showcase_screen.dart';
import 'package:lumi_companion/screens/system_awareness_screen.dart';
import 'package:lumi_companion/screens/overlay_chat_screen.dart';
import 'package:lumi_companion/services/lumi_state_manager.dart';
import 'package:lumi_companion/services/preferences_service.dart';
import 'package:lumi_companion/services/voice_conversation.dart';
import 'package:lumi_companion/widgets/reminder_settings.dart';

void main() {
  runApp(const MyApp());
}

@pragma('vm:entry-point')
void overlayChatMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OverlayChatApp());
}

@pragma('vm:entry-point')
void overlayVoiceMain() {
  WidgetsFlutterBinding.ensureInitialized();
  startVoiceConversation();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LumiStateManager(),
      child: MaterialApp(
        title: 'Lumi Companion',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.purple),
          useMaterial3: true,
        ),
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const platform = MethodChannel('com.example.lumi_companion/overlay');
  bool? _isOverlayActive;
  bool _isOverlayBusy = false;
  String? _overlayError;
  bool? _isWakeActive;
  bool _isWakeBusy = false;
  String? _wakeError;
  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  String? _apiKey;
  bool _isLoadingApiKey = true;
  bool _isSetupComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_isAndroid) {
      platform.setMethodCallHandler(_handleOverlayEvent);
      _syncOverlayState();
      _syncWakeState();
    }
    _loadData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isAndroid && !_isOverlayBusy) {
      _syncOverlayState();
    }
    if (state == AppLifecycleState.resumed && _isAndroid && !_isWakeBusy) {
      _syncWakeState();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isAndroid) platform.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _handleOverlayEvent(MethodCall call) async {
    if (call.method == 'overlayStateChanged' &&
        call.arguments is bool &&
        mounted) {
      setState(() {
        _isOverlayActive = call.arguments as bool;
        _overlayError = null;
      });
    } else if (call.method == 'wakeStateChanged' &&
        call.arguments is bool &&
        mounted) {
      setState(() {
        _isWakeActive = call.arguments as bool;
        _wakeError = null;
      });
    }
  }

  Future<void> _syncWakeState() async {
    try {
      final active = await platform.invokeMethod<bool>('isWakeActive');
      if (active == null) throw StateError('Không nhận được trạng thái micro.');
      if (mounted) setState(() => _isWakeActive = active);
    } on PlatformException catch (error) {
      if (mounted) setState(() => _wakeError = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted) {
        setState(() => _wakeError = 'Không tìm thấy chế độ câu gọi.');
      }
    } on StateError catch (error) {
      if (mounted) setState(() => _wakeError = error.message);
    }
  }

  Future<void> _setWakeActive(bool enabled) async {
    if (_isWakeBusy) return;
    if (enabled &&
        (_isOverlayActive != true || _apiKey?.trim().isNotEmpty != true)) {
      setState(
        () =>
            _wakeError = 'Hãy bật Lumi nổi và thiết lập Gemini API key trước.',
      );
      return;
    }
    if (enabled) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Nghe câu gọi Lumi'),
          content: const Text(
            'Micro sẽ nghe nền khi tính năng được bật. Câu gọi được nhận dạng '
            'trên máy, nhưng có thể nhận nhầm. Sau khi Lumi đáp, lời nói có '
            'thể được dịch vụ nhận dạng xử lý trực tuyến và tự động gửi cùng '
            'hồ sơ, một phần lịch sử tới Gemini. Có thể dùng hạn mức hoặc '
            'phát sinh phí. Nghe nền cũng tốn pin. Tắt bằng công tắc hoặc thông báo.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Bật'),
            ),
          ],
        ),
      );
      if (!mounted || accepted != true) return;
    }
    setState(() {
      _isWakeBusy = true;
      _wakeError = null;
    });
    try {
      if (enabled) {
        var notifications = await Permission.notification.status;
        if (!notifications.isGranted) {
          notifications = await Permission.notification.request();
        }
        if (!notifications.isGranted) {
          if (mounted) {
            setState(
              () => _wakeError = 'Cần bật thông báo Lumi để có nút dừng micro.',
            );
          }
          return;
        }
        final permission = await Permission.microphone.request();
        if (!permission.isGranted) {
          if (mounted) {
            setState(
              () => _wakeError = 'Cần cho phép micro trong cài đặt ứng dụng.',
            );
          }
          return;
        }
      }
      if (!mounted) return;
      final success = await platform.invokeMethod<bool>(
        enabled ? 'startWake' : 'stopWake',
      );
      if (success != true) {
        throw StateError('Không nhận được xác nhận từ Android.');
      }
      if (mounted) await _syncWakeState();
    } on PlatformException catch (error) {
      if (mounted) setState(() => _wakeError = error.message ?? error.code);
    } on MissingPluginException {
      if (mounted) {
        setState(() => _wakeError = 'Không tìm thấy chế độ câu gọi.');
      }
    } on StateError catch (error) {
      if (mounted) setState(() => _wakeError = error.message);
    } finally {
      if (mounted) setState(() => _isWakeBusy = false);
    }
  }

  Future<void> _syncOverlayState() async {
    if (!_isAndroid || _isOverlayBusy) return;
    setState(() => _isOverlayBusy = true);
    try {
      final active = await platform.invokeMethod<bool>('isOverlayActive');
      if (active == null) throw StateError('Không nhận được trạng thái Lumi.');
      if (!mounted) return;
      setState(() {
        _isOverlayActive = active;
        _overlayError = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _isOverlayActive = null;
        _overlayError =
            'Không kiểm tra được Lumi: ${error.message ?? error.code}';
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _isOverlayActive = null;
        _overlayError = 'Không tìm thấy chức năng hiển thị Lumi trên Android.';
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _isOverlayActive = null;
        _overlayError = error.message;
      });
    } finally {
      if (mounted) setState(() => _isOverlayBusy = false);
    }
  }

  Future<void> _loadData() async {
    try {
      final key = await PreferencesService.getApiKey();
      final isSetup = await PreferencesService.isSetupComplete();
      setState(() {
        _apiKey = key;
        _isSetupComplete = isSetup;
        _isLoadingApiKey = false;
      });
    } catch (e) {
      setState(() => _isLoadingApiKey = false);
    }
  }

  Future<void> _saveApiKey(String key) async {
    try {
      await PreferencesService.saveApiKey(key);
      setState(() => _apiKey = key);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('API Key lưu thành công!')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi lưu API Key: $e')));
    }
  }

  Future<void> _toggleOverlay() async {
    if (!mounted || !_isAndroid || _isOverlayBusy) return;
    if (_isOverlayActive == null) {
      await _syncOverlayState();
      return;
    }
    setState(() => _isOverlayBusy = true);
    try {
      if (_isOverlayActive == true) {
        await platform.invokeMethod('stopOverlay');
        if (mounted) setState(() => _isOverlayActive = false);
      } else {
        var permission = await Permission.systemAlertWindow.status;
        if (!permission.isGranted) {
          permission = await Permission.systemAlertWindow.request();
        }
        if (!permission.isGranted) {
          if (mounted) {
            setState(() {
              _overlayError =
                  'Hãy cho phép Lumi hiển thị trên ứng dụng khác, rồi thử lại.';
            });
          }
          return;
        }
        await platform.invokeMethod('startOverlay');
        if (mounted) setState(() => _isOverlayActive = true);
      }
      if (mounted) setState(() => _overlayError = null);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _overlayError =
              'Không thể bật hoặc ẩn Lumi: '
              '${error.message ?? error.code}',
        );
      }
    } on MissingPluginException {
      if (mounted)
        setState(() => _overlayError = 'Không tìm thấy chức năng Lumi.');
    } finally {
      if (mounted) setState(() => _isOverlayBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingApiKey) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Nếu chưa setup, hiển thị SetupScreen
    if (!_isSetupComplete) {
      return SetupScreen(
        onSetupComplete: () {
          setState(() => _isSetupComplete = true);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lumi Companion v1.0'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                height: 300,
                child: Image.asset(
                  'assets/images/lumi_master.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                !_isAndroid
                    ? 'Lumi nổi chỉ hỗ trợ Android'
                    : _overlayError ??
                          (_isOverlayActive == null
                              ? 'Đang kiểm tra Lumi...'
                              : _isOverlayActive!
                              ? 'Lumi đang nổi trên màn hình 👀'
                              : 'Lumi chưa hiển thị trên màn hình 💤'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 30),
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _apiKey == null
                            ? _showApiKeyDialog
                            : () => _navigateToChatScreen(),
                        icon: const Icon(Icons.chat),
                        label: Text(
                          _apiKey == null ? 'Thêm API Key' : 'Chat',
                          style: const TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 15,
                          ),
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 15),
                      ElevatedButton.icon(
                        onPressed: _apiKey == null
                            ? _showApiKeyDialog
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      FloatingOverlayScreen(apiKey: _apiKey!),
                                ),
                              ),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text(
                          'Trong app',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 15,
                          ),
                          backgroundColor: Colors.pink,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  ElevatedButton.icon(
                    onPressed: _isAndroid && !_isOverlayBusy
                        ? _toggleOverlay
                        : null,
                    icon: Icon(
                      _isOverlayActive == true
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    label: Text(
                      _isOverlayActive == null
                          ? 'Kiểm tra lại Lumi'
                          : _isOverlayActive!
                          ? 'Ẩn Lumi'
                          : 'Hiển thị Lumi (Android)',
                      style: const TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  if (_isAndroid)
                    SwitchListTile(
                      title: const Text('Gọi “Lumi ơi”'),
                      subtitle: Text(
                        _wakeError ??
                            (_isWakeBusy
                                ? 'Đang thay đổi trạng thái...'
                                : _isWakeActive == true
                                ? 'Chế độ gọi Lumi đang bật'
                                : 'Chỉ nghe khi cậu bật tính năng này'),
                      ),
                      value: _isWakeActive == true,
                      onChanged: _isWakeBusy || _isWakeActive == null
                          ? null
                          : _setWakeActive,
                    ),
                  if (_isAndroid) const ReminderSettings(),
                  const SizedBox(width: 15),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EmotionShowcaseScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.emoji_emotions),
                    label: const Text(
                      'Emotions',
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 15),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SystemAwarenessScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.battery_alert),
                    label: const Text(
                      'Thông tin thiết bị',
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.purple[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Version 1.0-1.4 - Living Character + Emotions + System Awareness',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '✓ Floating overlay character\n'
                      '✓ Draggable window\n'
                      '✓ AI Chat với Gemini\n'
                      '✓ Giọng nói tiếng Việt\n'
                      '✓ Emotion detection & animations\n'
                      '✓ 8 cảm xúc khác nhau\n'
                      '• Theo dõi pin và thời gian trong màn hình chat\n'
                      '• Cần kiểm tra trên điện thoại',
                      style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_apiKey != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      border: Border.all(color: Colors.green[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'API Key đã được lưu ✓',
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, size: 18),
                          onPressed: _showApiKeyDialog,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 24,
                            minHeight: 24,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showApiKeyDialog() {
    final controller = TextEditingController(text: _apiKey ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gemini API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Nhập Gemini API Key của cậu:\n(Lấy từ https://aistudio.google.com/app/apikey)',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Paste API key...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              obscureText: true,
              maxLines: 1,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                _saveApiKey(controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _navigateToChatScreen() {
    if (_apiKey == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng thêm API Key trước!')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChatScreen(apiKey: _apiKey!)),
    );
  }
}
