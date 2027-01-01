import '../models/message_model.dart';

class ChatHistoryHelper {
  static List<Message> convertToMessages(List<Map<String, dynamic>> history) {
    return history.map((row) {
      return Message(
        content: row['aiResponse'] as String,
        type: MessageType.assistant,
      );
    }).toList();
  }

  static String getEmotionSummary(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return 'trung lập';

    final emotions = <String, int>{};
    for (var row in history) {
      final emotion = row['emotion'] as String;
      emotions[emotion] = (emotions[emotion] ?? 0) + 1;
    }

    final topEmotion = emotions.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    return topEmotion;
  }

  static int getTodayMessageCount(List<Map<String, dynamic>> history) {
    final today = DateTime.now();
    return history
        .where((row) {
          final timestamp = DateTime.parse(row['timestamp'] as String);
          return timestamp.year == today.year &&
              timestamp.month == today.month &&
              timestamp.day == today.day;
        })
        .length;
  }

  static Map<String, dynamic> getConversationStats(List<Map<String, dynamic>> history) {
    return {
      'totalMessages': history.length,
      'todayMessages': getTodayMessageCount(history),
      'topEmotion': getEmotionSummary(history),
      'lastMessageTime': history.isNotEmpty ? history.last['timestamp'] : null,
    };
  }
}
