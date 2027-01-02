import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/models/animated_reply.dart';

void main() {
  test('tách lời nói khỏi biểu cảm và chuyển động', () {
    final reply = AnimatedReply.parse(
      '{"text":"Sao cậu buồn thế?","expression":"nervous","motion":"Tilt"}',
    );
    expect(reply.text, 'Sao cậu buồn thế?');
    expect(reply.expression, 'nervous');
    expect(reply.motion, 'Tilt');
  });

  test(
    'không chấp nhận nội dung trống hoặc chuyển động tự động không hỗ trợ',
    () {
      expect(
        () => AnimatedReply.parse(
          '{"text":"","expression":"smile","motion":"Nod"}',
        ),
        throwsFormatException,
      );
      expect(
        () => AnimatedReply.parse(
          '{"text":"Chào","expression":"smile","motion":"WaveR"}',
        ),
        throwsFormatException,
      );
      expect(
        () => AnimatedReply.parse('không phải JSON'),
        throwsFormatException,
      );
    },
  );
}
