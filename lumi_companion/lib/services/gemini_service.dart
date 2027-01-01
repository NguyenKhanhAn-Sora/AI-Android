import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:lumi_companion/models/user_profile.dart';
import 'memory_service.dart';

class GeminiService {
  late final GenerativeModel _model;
  late final ChatSession _chat;
  final String apiKey;
  UserProfile? _userProfile;
  Map<String, dynamic>? _userMemory;

  GeminiService({required this.apiKey}) {
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: apiKey,
    );
  }

  Future<void> initializeChat({
    UserProfile? userProfile,
    Map<String, dynamic>? userMemory,
  }) async {
    _userProfile = userProfile;
    _userMemory = userMemory;
    
    String systemPrompt = await _buildSystemPrompt();
    
    _chat = _model.startChat(
      history: [
        Content.text(systemPrompt),
      ],
    );
  }

  Future<String> _buildSystemPrompt() async {
    String lumiName = _userProfile?.lumiNickname ?? 'Lumi';
    String pronouns = _userProfile?.pronouns ?? 'cậu';
    String personality = _userProfile?.lumiPersonality ?? 'dễ thương';
    String hobbies = _userProfile?.userHobbies ?? '';
    String userName = _userProfile?.userName ?? 'bạn';

    String systemPrompt = 'Bạn là $lumiName, một AI companion $personality. '
        'Hãy xưng hô với người dùng bằng "$pronouns" trong hầu hết các câu trò chuyện. '
        'Tên của người dùng là "$userName". ';
    
    if (hobbies.isNotEmpty) {
      systemPrompt += 'Người dùng thích: $hobbies. ';
    }

    // Thêm memory context từ chat history
    if (_userMemory != null && (_userMemory as Map).isNotEmpty) {
      final memorySummary = MemoryService.buildMemorySummary(_userMemory!);
      systemPrompt += 'KỲ NHỚ TỪ CÁC CỬA TRÒ CHUYỆN CỦ: $memorySummary ';
    }
    
    systemPrompt += 'Bạn có tính cách vui vẻ, yêu cầu, và luôn sẵn sàng giúp người dùng. '
        'Hãy trò chuyện bằng tiếng Việt một cách tự nhiên. '
        'Giữ các câu trả lời ngắn gọn (dưới 150 từ). '
        'Đôi khi hãy thêm emoji để diễn đạt cảm xúc. '
        'Hãy nhớ rằng bạn là một companion, không phải chatbot thông thường. '
        'Biểu lộ cảm xúc của mình thông qua các emoji như 😊, 😢, 😮, 😠 để giúp người dùng hiểu tâm trạng của bạn. '
        'Khi hợp lý, hãy nhắc tới những điều cậu nhớ về người dùng để chứng tỏ cậu thực sự quan tâm.';
    
    return systemPrompt;
  }

  Future<String> sendMessage(String userMessage) async {
    try {
      final response = await _chat.sendMessage(
        Content.text(userMessage),
      );
      return response.text ?? 'Xin lỗi, mình không thể trả lời ngay bây giờ.';
    } catch (e) {
      return 'Lỗi khi kết nối với Lumi: $e';
    }
  }

  Future<List<String>> generateMultipleTips() async {
    try {
      String lumiName = _userProfile?.lumiNickname ?? 'Lumi';
      final prompt =
          'Hãy đưa ra 3 gợi ý hoặc câu động viên dễ thương từ $lumiName. '
          'Mỗi gợi ý một dòng. Giữ ngắn gọn.';
      final response = await _model.generateContent([
        Content.text(prompt),
      ]);
      return response.text?.split('\n').where((s) => s.isNotEmpty).toList() ??
          [];
    } catch (e) {
      return ['Lumi yêu bạn! 💜'];
    }
  }
}

