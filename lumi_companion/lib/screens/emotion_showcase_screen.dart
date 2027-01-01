import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/lumi_state_manager.dart';
import '../models/lumi_emotion.dart';

class EmotionShowcaseScreen extends StatefulWidget {
  const EmotionShowcaseScreen({super.key});

  @override
  State<EmotionShowcaseScreen> createState() => _EmotionShowcaseScreenState();
}

class _EmotionShowcaseScreenState extends State<EmotionShowcaseScreen> {
  final List<LumiEmotion> emotions = LumiEmotion.values;
  int currentIndex = 0;

  Future<void> _playCurrentEmotion() async {
    final lumiState = context.read<LumiStateManager>();
    await lumiState.playEmotion(emotions[currentIndex]);
  }

  Future<void> _playNext() async {
    setState(() {
      currentIndex = (currentIndex + 1) % emotions.length;
    });
    await _playCurrentEmotion();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lumi Emotion Showcase'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Lumi character display
            Consumer<LumiStateManager>(
              builder: (context, lumiState, _) {
                return Column(
                  children: [
                    // Emoji hiển thị
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.8, end: 1.3).animate(
                        CurvedAnimation(
                          parent: lumiState.emotionController,
                          curve: Curves.elasticOut,
                        ),
                      ),
                      child: Text(
                        lumiState.currentEmotion.getEmoji(),
                        style: const TextStyle(fontSize: 80),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Emotion description
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.purple[100],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        lumiState.currentEmotion.getDescription(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.purple[900],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 40),
            // Grid of emotions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 1,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: emotions.length,
                itemBuilder: (context, index) {
                  final emotion = emotions[index];
                  return Builder(
                    builder: (context) {
                      final isSelected = context.select<LumiStateManager, bool>(
                        (state) {
                          return state.currentEmotion == emotion;
                        },
                      );

                      return GestureDetector(
                        onTap: () {
                          setState(() => currentIndex = index);
                          _playCurrentEmotion();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? Colors.purple : Colors.grey,
                              width: isSelected ? 3 : 1,
                            ),
                            color: isSelected
                                ? Colors.purple[100]
                                : Colors.grey[100],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  emotion.getEmoji(),
                                  style: const TextStyle(fontSize: 32),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  emotion.name,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 40),
            // Test messages
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Test Message Detection',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildTestMessageButton(
                    'Cậu thực sự tuyệt vời! 😊',
                    LumiEmotion.happy,
                  ),
                  const SizedBox(height: 8),
                  _buildTestMessageButton(
                    'Tôi rất buồn... 😢',
                    LumiEmotion.sad,
                  ),
                  const SizedBox(height: 8),
                  _buildTestMessageButton(
                    'Cái gì vậy? Ngạc nhiên lắm! 😮',
                    LumiEmotion.surprised,
                  ),
                  const SizedBox(height: 8),
                  _buildTestMessageButton(
                    'Tôi rất giận! 😠',
                    LumiEmotion.angry,
                  ),
                  const SizedBox(height: 8),
                  _buildTestMessageButton(
                    'Để tôi suy nghĩ... 🤔',
                    LumiEmotion.thinking,
                  ),
                  const SizedBox(height: 8),
                  _buildTestMessageButton(
                    'Quá phấn khích! 🎉',
                    LumiEmotion.excited,
                  ),
                  const SizedBox(height: 8),
                  _buildTestMessageButton(
                    'Tôi không hiểu 😕',
                    LumiEmotion.confused,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            // Control buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton.icon(
                    onPressed: _playNext,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Tiếp theo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<LumiStateManager>().resetState();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTestMessageButton(String message, LumiEmotion expectedEmotion) {
    return ElevatedButton(
      onPressed: () async {
        final detectedEmotion = EmotionDetector.detectFromText(message);
        await context.read<LumiStateManager>().playEmotion(detectedEmotion);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Detected: ${detectedEmotion.getDescription()} '
              '${detectedEmotion.getEmoji()}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.purple[100],
        foregroundColor: Colors.purple[900],
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Text(message),
    );
  }
}
