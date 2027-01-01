enum LumiEmotion {
  happy,
  sad,
  surprised,
  angry,
  neutral,
  thinking,
  excited,
  confused,
}

extension LumiEmotionExtension on LumiEmotion {
  String getEmoji() {
    switch (this) {
      case LumiEmotion.happy:
        return '😊';
      case LumiEmotion.sad:
        return '😢';
      case LumiEmotion.surprised:
        return '😮';
      case LumiEmotion.angry:
        return '😠';
      case LumiEmotion.thinking:
        return '🤔';
      case LumiEmotion.excited:
        return '🎉';
      case LumiEmotion.confused:
        return '😕';
      case LumiEmotion.neutral:
        return '😐';
    }
  }

  String getEmotionEmoji() {
    return getEmoji();
  }

  String getDescription() {
    switch (this) {
      case LumiEmotion.happy:
        return 'Vui vẻ';
      case LumiEmotion.sad:
        return 'Buồn';
      case LumiEmotion.surprised:
        return 'Ngạc nhiên';
      case LumiEmotion.angry:
        return 'Giận dỗi';
      case LumiEmotion.thinking:
        return 'Đang suy nghĩ';
      case LumiEmotion.excited:
        return 'Phấn khích';
      case LumiEmotion.confused:
        return 'Bối rối';
      case LumiEmotion.neutral:
        return 'Bình thường';
    }
  }
}

class EmotionDetector {
  static LumiEmotion detectFromText(String text) {
    final lowerText = text.toLowerCase();

    // Vui vẻ
    if (_containsAny(lowerText, [
      'vui',
      'haha',
      'hehe',
      'tuyệt',
      'tốt',
      'thích',
      'yêu',
      '😊',
      '😄',
      '😃',
      '🎉',
      'tuyệt vời',
      'tuyệt lắm',
      'quá tốt',
      'quá hay',
    ])) {
      return LumiEmotion.happy;
    }

    // Buồn
    if (_containsAny(lowerText, [
      'buồn',
      'khó',
      'tệ',
      'thất vọng',
      'tuyệt vọng',
      '😢',
      '😭',
      '🥺',
      'không tốt',
      'tệ hại',
      'đau lòng',
    ])) {
      return LumiEmotion.sad;
    }

    // Ngạc nhiên
    if (_containsAny(lowerText, [
      'gì vậy',
      'không thể',
      'sao lại',
      'wow',
      'omg',
      '😮',
      '😲',
      '🤩',
      'chà',
      'mẹ kiếp',
    ])) {
      return LumiEmotion.surprised;
    }

    // Giận dỗi
    if (_containsAny(lowerText, [
      'giận',
      'tức',
      'mẹ kiếp',
      'cái quái gì',
      'ngu dốt',
      '😠',
      '😡',
      '🤬',
      'khinh thường',
    ])) {
      return LumiEmotion.angry;
    }

    // Phấn khích
    if (_containsAny(lowerText, [
      'phấn khích',
      'tuyệt vời',
      'tuyệt lắm',
      'quá hay',
      '🎉',
      '🥳',
      'wow',
      'amazing',
      'awesome',
      'siêu',
    ])) {
      return LumiEmotion.excited;
    }

    // Bối rối
    if (_containsAny(lowerText, [
      'không hiểu',
      'gì vậy',
      'rối',
      'confuse',
      '😕',
      '🤷',
      'gì chứ',
      'không rõ',
    ])) {
      return LumiEmotion.confused;
    }

    // Đang suy nghĩ
    if (_containsAny(lowerText, [
      'hm',
      'hmm',
      'để tôi',
      'chờ',
      'đợi',
      'suy nghĩ',
      '🤔',
      'tìm hiểu',
      'xem xét',
    ])) {
      return LumiEmotion.thinking;
    }

    return LumiEmotion.neutral;
  }

  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any((keyword) => text.contains(keyword));
  }
}
