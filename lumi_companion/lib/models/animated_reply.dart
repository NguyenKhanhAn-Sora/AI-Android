import 'dart:convert';

class AnimatedReply {
  const AnimatedReply({
    required this.text,
    required this.expression,
    required this.motion,
  });

  final String text;
  final String expression;
  final String motion;

  static const expressions = [
    'none',
    'smile',
    'laugh',
    'wink',
    'angry',
    'sad',
    'surprised',
    'shy',
    'nervous',
    'relieved',
    'smug',
    'unimpressed',
  ];
  static const motions = [
    'none',
    'Nod',
    'Shake',
    'Tilt',
    'Flinch',
    'Bounce',
    'Droop',
    'Wink',
    'Giggle',
    'Bow',
    'TurnAway',
  ];

  factory AnimatedReply.parse(String json) {
    final value = jsonDecode(json);
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Câu trả lời hoạt ảnh không hợp lệ.');
    }
    final text = value['text'];
    final expression = value['expression'];
    final motion = value['motion'];
    if (text is! String ||
        text.trim().isEmpty ||
        expression is! String ||
        !expressions.contains(expression) ||
        motion is! String ||
        !motions.contains(motion)) {
      throw const FormatException(
        'Câu trả lời hoạt ảnh thiếu nội dung hoặc có trạng thái không hợp lệ.',
      );
    }
    return AnimatedReply(text: text, expression: expression, motion: motion);
  }
}
