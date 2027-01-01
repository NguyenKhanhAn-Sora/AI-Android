import 'package:lumi_companion/services/preferences_service.dart';

class MemoryService {
  static Future<Map<String, dynamic>> buildUserContext() async {
    try {
      // Lấy chat history (50 tin nhắn gần nhất)
      final history = await PreferencesService.getChatHistory(limit: 50);
      
      if (history.isEmpty) {
        return {
          'hobbies': [],
          'recentTopics': [],
          'mood': 'neutral',
          'conversationCount': 0,
          'lastInteractionTime': null,
          'interestKeywords': [],
        };
      }

      // Phân tích history
      final hobbies = _extractHobbies(history);
      final recentTopics = _extractTopics(history);
      final mood = _analyzeMood(history);
      final keywords = _extractKeywords(history);
      final lastTime = _getLastInteractionTime(history);
      final conversationCount = history.length;

      return {
        'hobbies': hobbies,
        'recentTopics': recentTopics,
        'mood': mood,
        'conversationCount': conversationCount,
        'lastInteractionTime': lastTime,
        'interestKeywords': keywords,
      };
    } catch (e) {
      return {
        'hobbies': [],
        'recentTopics': [],
        'mood': 'neutral',
        'conversationCount': 0,
        'lastInteractionTime': null,
        'interestKeywords': [],
      };
    }
  }

  // Trích xuất sở thích từ history
  static List<String> _extractHobbies(List<Map<String, dynamic>> history) {
    final hobbyKeywords = [
      'game', 'chơi game', 'lập trình', 'code', 'coding',
      'đọc', 'sách', 'phim', 'xem phim', 'nghe nhạc', 'nhạc',
      'thể thao', 'chạy', 'yoga', 'tập gym', 'thể hình',
      'nấu ăn', 'ăn', 'du lịch', 'du lịch', 'vẽ', 'họa sĩ',
      'viết', 'viết blog', 'social media', 'tiktok', 'youtube',
      'xe', 'ô tô', 'xe máy', 'mô tô', 'racing',
      'múa', 'hát', 'karaoke', 'mc', 'acting', 'diễn',
      'crypto', 'đầu tư', 'stock', 'chứng khoán',
      'travel', 'backpack', 'hiking', 'leo núi', 'ngoài trời'
    ];

    final foundHobbies = <String>{};

    for (var row in history) {
      final message = '${row['userMessage']} ${row['aiResponse']}'.toLowerCase();
      for (var hobby in hobbyKeywords) {
        if (message.contains(hobby) && hobby.length > 2) {
          foundHobbies.add(hobby);
        }
      }
    }

    return foundHobbies.toList();
  }

  // Trích xuất những chủ đề gần đây
  static List<String> _extractTopics(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return [];

    final topicKeywords = [
      'công việc', 'boss', 'nhân viên', 'đơn vị', 'project',
      'gia đình', 'bố', 'mẹ', 'anh', 'em', 'người yêu',
      'bạn', 'bạn bè', 'anh em', 'bằng hữu',
      'trường', 'học', 'bài tập', 'kỳ thi', 'thi',
      'sức khỏe', 'bệnh', 'đau', 'mệt', 'mệt mỏi',
      'tình yêu', 'yêu', 'hẹn hò', 'chia tay',
      'mơ ước', 'tương lai', 'kế hoạch', 'mục tiêu',
      'tâm trạng', 'buồn', 'vui', 'giận', 'tức',
      'mua sắm', 'tiền', 'chi tiêu', 'tiết kiệm'
    ];

    final foundTopics = <String>{};
    // Chỉ xem 10 tin nhắn gần nhất
    final recentMessages = history.length > 10 ? history.sublist(0, 10) : history;

    for (var row in recentMessages) {
      final message = '${row['userMessage']} ${row['aiResponse']}'.toLowerCase();
      for (var topic in topicKeywords) {
        if (message.contains(topic)) {
          foundTopics.add(topic);
        }
      }
    }

    return foundTopics.toList();
  }

  // Phân tích tâm trạng chung
  static String _analyzeMood(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return 'neutral';

    int happyCount = 0;
    int sadCount = 0;
    int angryCount = 0;
    int surprisedCount = 0;

    for (var row in history) {
      final emotion = row['emotion'] as String;
      switch (emotion) {
        case 'happy':
          happyCount++;
          break;
        case 'sad':
          sadCount++;
          break;
        case 'angry':
          angryCount++;
          break;
        case 'surprised':
          surprisedCount++;
          break;
      }
    }

    // Xác định tâm trạng chủ yếu
    final max = [happyCount, sadCount, angryCount, surprisedCount].reduce((a, b) => a > b ? a : b);

    if (max == happyCount && happyCount > 0) return 'happy';
    if (max == sadCount && sadCount > 0) return 'sad';
    if (max == angryCount && angryCount > 0) return 'angry';
    if (max == surprisedCount && surprisedCount > 0) return 'surprised';

    return 'neutral';
  }

  // Lấy thời gian tương tác cuối cùng
  static String? _getLastInteractionTime(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return null;
    return history.last['timestamp'] as String;
  }

  // Trích xuất từ khóa quan trọng
  static List<String> _extractKeywords(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return [];

    final keywordMap = <String, int>{};
    final stopwords = ['là', 'và', 'của', 'để', 'từ', 'có', 'không', 'được', 'khi', 'thì', 'này', 'mình', 'tớ', 'cậu', 'bạn', 'a', 'ơi', 'nhé'];

    for (var row in history) {
      final message = row['userMessage'] as String;
      final words = message.toLowerCase().split(RegExp(r'[\s,\.!?]+'));

      for (var word in words) {
        if (word.length > 3 && !stopwords.contains(word)) {
          keywordMap[word] = (keywordMap[word] ?? 0) + 1;
        }
      }
    }

    // Lấy top 5 từ khóa
    final sorted = keywordMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(5).map((e) => e.key).toList();
  }

  // Tạo memory summary cho system prompt
  static String buildMemorySummary(Map<String, dynamic> context) {
    final hobbies = (context['hobbies'] as List).join(', ');
    final topics = (context['recentTopics'] as List).join(', ');
    final mood = context['mood'] as String;
    final conversationCount = context['conversationCount'] as int;

    String summary = '';

    if (conversationCount > 0) {
      summary += 'Cậu và mình đã trò chuyện $conversationCount lần. ';
    }

    if (hobbies.isNotEmpty) {
      summary += 'Cậu thích: $hobbies. ';
    }

    if (topics.isNotEmpty) {
      summary += 'Gần đây cậu hay nói về: $topics. ';
    }

    if (mood != 'neutral') {
      summary += 'Tâm trạng gần đây của cậu: $mood. ';
    }

    return summary.isNotEmpty
        ? summary + 'Hãy nhắc đến những điều này trong hội thoại để cho cậu thấy mình thực sự quan tâm!'
        : 'Đây là lần đầu chúng mình trò chuyện. Hãy tìm hiểu về cậu!';
  }
}
