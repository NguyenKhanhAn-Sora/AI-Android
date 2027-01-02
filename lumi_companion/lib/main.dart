import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/screens/chat_screen.dart';
import 'package:lumi_companion/screens/setup_screen.dart';
import 'package:lumi_companion/screens/api_key_setup_screen.dart';
import 'package:lumi_companion/screens/floating_overlay_screen.dart';
import 'package:lumi_companion/screens/emotion_showcase_screen.dart';
import 'package:lumi_companion/screens/system_awareness_screen.dart';
import 'package:lumi_companion/screens/overlay_chat_screen.dart';
import 'package:lumi_companion/services/lumi_state_manager.dart';
import 'package:lumi_companion/services/preferences_service.dart';
import 'package:lumi_companion/services/voice_conversation.dart';
import 'package:lumi_companion/widgets/lumi_home_dashboard.dart';
import 'package:lumi_companion/widgets/lumi_splash_screen.dart';
import 'package:lumi_companion/widgets/api_key_edit_dialog.dart';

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
        title: 'Lumi AI',
        debugShowCheckedModeBanner: false,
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
  bool _loadFailed = false;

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
    setState(() {
      _isLoadingApiKey = true;
      _loadFailed = false;
    });
    try {
      final key = await PreferencesService.getApiKey();
      final isSetup = await PreferencesService.isSetupComplete();
      if (!mounted) return;
      setState(() {
        _apiKey = key;
        _isSetupComplete = isSetup;
        _isLoadingApiKey = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingApiKey = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _saveApiKey(String key) async {
    await PreferencesService.saveApiKey(key);
    if (mounted) setState(() => _apiKey = key);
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
      return const LumiSplashScreen();
    }

    if (_loadFailed) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Không thể tải dữ liệu Lumi. Hãy thử lại.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loadData,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_isSetupComplete) {
      return SetupScreen(
        onSetupComplete: () {
          setState(() => _isSetupComplete = true);
        },
      );
    }

    if (_apiKey?.trim().isNotEmpty != true) {
      return ApiKeySetupScreen(onSave: _saveApiKey);
    }

    return LumiHomeDashboard(
      isAndroid: _isAndroid,
      overlayActive: _isOverlayActive,
      overlayBusy: _isOverlayBusy,
      overlayError: _overlayError,
      wakeActive: _isWakeActive,
      wakeBusy: _isWakeBusy,
      wakeError: _wakeError,
      onToggleOverlay: _toggleOverlay,
      onToggleWake: _setWakeActive,
      onChat: _navigateToChatScreen,
      onInApp: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FloatingOverlayScreen(apiKey: _apiKey!),
        ),
      ),
      onEmotions: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const EmotionShowcaseScreen()),
      ),
      onDeviceInfo: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SystemAwarenessScreen()),
      ),
      onEditKey: _showApiKeyDialog,
    );
  }

  void _showApiKeyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          ApiKeyEditDialog(currentKey: _apiKey ?? '', onSave: _saveApiKey),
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
