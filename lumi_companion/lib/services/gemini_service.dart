import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  late final GenerativeModel _model;
  late final ChatSession _chat;
  final String apiKey;

  GeminiService({required this.apiKey}) {
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: apiKey,
    );
  }

  void initializeChat() {
    _chat = _model.startChat(
      history: [
        // System prompt để Lumi có tính cách
        Content.text(
          'Bạn là Lumi, một AI companion dễ thương và thân thiện. '
          'Bạn có tính cách vui vẻ, yêu cầu, và luôn sẵn sàng giúp người dùng. '
          'Hãy trò chuyện bằng tiếng Việt một cách tự nhiên. '
          'Giữ các câu trả lời ngắn gọn (dưới 150 từ). '
          'Đôi khi hãy thêm emoji để diễn đạt cảm xúc. '
          'Hãy nhớ rằng bạn là một companion, không phải chatbot thông thường.',
        ),
      ],
    );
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
      final prompt =
          'Hãy đưa ra 3 gợi ý hoặc câu động viên dễ thương từ Lumi. '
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
