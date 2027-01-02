import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:lumi_companion/models/user_profile.dart';
import 'package:lumi_companion/models/animated_reply.dart';

import 'memory_service.dart';

class GeminiService {
  late GenerativeModel _model;
  late ChatSession _chat;
  final String apiKey;
  final bool animatedResponses;
  AnimatedReply? lastAnimatedReply;
  UserProfile? _userProfile;
  Map<String, dynamic>? _userMemory;

  GeminiService({required this.apiKey, this.animatedResponses = false});

  Future<void> initializeChat({
    UserProfile? userProfile,
    Map<String, dynamic>? userMemory,
    List<Map<String, dynamic>> recentHistory = const [],
  }) async {
    _userProfile = userProfile;
    _userMemory = userMemory;

    final systemPrompt = await _buildSystemPrompt();
    _model = GenerativeModel(
      model: 'gemini-3.5-flash-lite',
      apiKey: apiKey,
      systemInstruction: Content.system(systemPrompt),
      generationConfig: animatedResponses
          ? GenerationConfig(
              responseMimeType: 'application/json',
              responseSchema: Schema.object(
                properties: {
                  'text': Schema.string(),
                  'expression': Schema.enumString(
                    enumValues: AnimatedReply.expressions,
                  ),
                  'motion': Schema.enumString(
                    enumValues: AnimatedReply.motions,
                  ),
                },
                requiredProperties: ['text', 'expression', 'motion'],
              ),
            )
          : null,
    );
    final history = <Content>[];
    for (final row in recentHistory.skip(
      recentHistory.length > 5 ? recentHistory.length - 5 : 0,
    )) {
      final userMessage = row['userMessage'];
      final aiResponse = row['aiResponse'];
      if (userMessage is String &&
          aiResponse is String &&
          userMessage.isNotEmpty &&
          aiResponse.isNotEmpty) {
        history.add(Content.text(userMessage));
        history.add(Content.model([TextPart(aiResponse)]));
      }
    }
    _chat = _model.startChat(history: history);
  }

  Future<String> _buildSystemPrompt() async {
    String lumiName = _userProfile?.lumiNickname ?? 'Lumi';
    String pronouns = _userProfile?.pronouns ?? 'cậu';
    String personality = _userProfile?.lumiPersonality ?? 'dễ thương';
    String hobbies = _userProfile?.userHobbies ?? '';
    String userName = _userProfile?.userName ?? 'bạn';

    String systemPrompt =
        'Bạn là $lumiName, một AI companion $personality. '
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

    systemPrompt +=
        'Bạn có tính cách vui vẻ, yêu cầu, và luôn sẵn sàng giúp người dùng. '
        'Hãy trò chuyện bằng tiếng Việt một cách tự nhiên. '
        'Giữ các câu trả lời ngắn gọn (dưới 150 từ). '
        'Không khẳng định đã đặt, sửa hay tắt báo thức; việc đó cần ứng dụng Đồng hồ xác nhận. '
        'Không khẳng định đã lưu, sửa hay xóa lời nhắc khi chưa được hệ thống xác nhận. '
        'Đôi khi hãy thêm emoji để diễn đạt cảm xúc. '
        'Hãy nhớ rằng bạn là một companion, không phải chatbot thông thường. '
        'Biểu lộ cảm xúc của mình thông qua các emoji như 😊, 😢, 😮, 😠 để giúp người dùng hiểu tâm trạng của bạn. '
        'Khi hợp lý, hãy nhắc tới những điều cậu nhớ về người dùng để chứng tỏ cậu thực sự quan tâm.';

    if (animatedResponses) {
      systemPrompt +=
          ' Trả về JSON gồm text, expression và motion. text chỉ chứa lời nói tự nhiên. '
          'Chọn expression phù hợp ngữ cảnh và thái độ của bạn; ví dụ nervous khi lo lắng cho người dùng. '
          'Chọn motion phù hợp hoặc none; không cần hành động trong mọi lượt. '
          'Không viết tên biểu cảm hay hành động trong text.';
    }
    return systemPrompt;
  }

  Future<String> sendMessage(
    String userMessage, {
    String? systemContext,
  }) async {
    lastAnimatedReply = null;
    final response = await _chat.sendMessage(
      Content.text(
        systemContext == null
            ? userMessage
            : 'Thông tin thiết bị tại thời điểm gửi (chỉ dùng khi phù hợp): '
                  '$systemContext\nTin nhắn của người dùng: $userMessage',
      ),
    );
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw StateError('Gemini không trả về nội dung. Hãy thử lại.');
    }
    if (!animatedResponses) return text;
    final reply = AnimatedReply.parse(text);
    lastAnimatedReply = reply;
    return reply.text;
  }

  Future<List<String>> generateMultipleTips() async {
    try {
      String lumiName = _userProfile?.lumiNickname ?? 'Lumi';
      final prompt =
          'Hãy đưa ra 3 gợi ý hoặc câu động viên dễ thương từ $lumiName. '
          'Mỗi gợi ý một dòng. Giữ ngắn gọn.';
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text?.split('\n').where((s) => s.isNotEmpty).toList() ??
          [];
    } catch (e) {
      return ['Lumi yêu bạn! 💜'];
    }
  }
}
