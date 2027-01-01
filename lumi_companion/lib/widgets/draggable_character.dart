import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/lumi_state_manager.dart';
import '../services/draggable_position_service.dart';
import '../models/lumi_emotion.dart';

class DraggableCharacterWidget extends StatefulWidget {
  final String characterImagePath;
  final double characterSize;
  final VoidCallback? onTap;

  const DraggableCharacterWidget({
    super.key,
    required this.characterImagePath,
    this.characterSize = 120,
    this.onTap,
  });

  @override
  State<DraggableCharacterWidget> createState() =>
      _DraggableCharacterWidgetState();
}

class _DraggableCharacterWidgetState extends State<DraggableCharacterWidget> {
  late double _dx;
  late double _dy;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _dx = 300;
    _dy = 500;
    _loadPosition();
  }

  Future<void> _loadPosition() async {
    final position = await DraggablePositionService.getLastPosition();
    if (!mounted) return;
    setState(() {
      _dx = position['dx'] ?? 300.0;
      _dy = position['dy'] ?? 500.0;
    });
  }

  void _updatePosition(double dx, double dy) {
    final screenSize = MediaQuery.of(context).size;
    final characterSize = widget.characterSize;

    final clampedDx = dx.clamp(0.0, screenSize.width - characterSize);
    final clampedDy = dy.clamp(0.0, screenSize.height - characterSize);

    setState(() {
      _dx = clampedDx;
      _dy = clampedDy;
    });
  }

  Future<void> _savePosition() async {
    await DraggablePositionService.savePosition(dx: _dx, dy: _dy);
  }

  Color _getEmotionColor(LumiEmotion emotion) {
    switch (emotion) {
      case LumiEmotion.happy:
        return Colors.yellow[700]!;
      case LumiEmotion.sad:
        return Colors.blue[700]!;
      case LumiEmotion.surprised:
        return Colors.orange[700]!;
      case LumiEmotion.angry:
        return Colors.red[700]!;
      case LumiEmotion.thinking:
        return Colors.purple[700]!;
      case LumiEmotion.excited:
        return Colors.pink[700]!;
      case LumiEmotion.confused:
        return Colors.indigo[700]!;
      case LumiEmotion.neutral:
        return Colors.grey[700]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LumiStateManager>(
      builder: (context, lumiState, _) {
        return Positioned(
          left: _dx,
          top: _dy,
          child: GestureDetector(
            onPanStart: (_) {
              setState(() => _isDragging = true);
              lumiState.playTapAnimation();
            },
            onPanUpdate: (details) {
              _updatePosition(_dx + details.delta.dx, _dy + details.delta.dy);
            },
            onPanEnd: (_) {
              setState(() => _isDragging = false);
              _savePosition();
            },
            onTap: widget.onTap,
            child: Transform.scale(
              scale: lumiState.scaleX,
              child: Opacity(
                opacity: lumiState.opacity,
                child: Column(
                  children: [
                    // Emoji hiển thị cảm xúc
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.8, end: 1.3).animate(
                        CurvedAnimation(
                          parent: lumiState.emotionController,
                          curve: Curves.elasticOut,
                        ),
                      ),
                      child: Text(
                        lumiState.currentEmotion.getEmoji(),
                        style: const TextStyle(fontSize: 40),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Character image with emotion border
                    Container(
                      width: widget.characterSize,
                      height: widget.characterSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _getEmotionColor(lumiState.currentEmotion),
                          width: _isDragging ? 4 : 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _getEmotionColor(lumiState.currentEmotion)
                                .withValues(alpha: _isDragging ? 0.6 : 0.3),
                            blurRadius: _isDragging ? 25 : 15,
                            spreadRadius: _isDragging ? 3 : 1,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          widget.characterImagePath,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    // Emotion name
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getEmotionColor(lumiState.currentEmotion)
                              .withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          lumiState.currentEmotion.getDescription(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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
