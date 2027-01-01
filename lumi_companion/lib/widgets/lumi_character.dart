import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/lumi_state_manager.dart';
import '../services/animation_service.dart';
import '../models/lumi_emotion.dart';

class LumiCharacter extends StatefulWidget {
  final String imagePath;
  final VoidCallback onTap;

  const LumiCharacter({
    super.key,
    required this.imagePath,
    required this.onTap,
  });

  @override
  State<LumiCharacter> createState() => _LumiCharacterState();
}

class _LumiCharacterState extends State<LumiCharacter>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _scaleController.forward().then((_) {
      _scaleController.reverse();
    });
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LumiStateManager>(
      builder: (context, lumiState, child) {
        return GestureDetector(
          onTap: _handleTap,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Opacity(
              opacity: lumiState.opacity,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..setEntry(0, 0, lumiState.scaleX),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Biểu cảm cảm xúc
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: EmotionState(
                          emotion: lumiState.currentEmotion,
                          message: '',
                        ).getEmotionColor(),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          lumiState.currentEmotion.getEmoji(),
                          style: const TextStyle(fontSize: 40),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Ảnh nhân vật
                    Image.asset(
                      widget.imagePath,
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
