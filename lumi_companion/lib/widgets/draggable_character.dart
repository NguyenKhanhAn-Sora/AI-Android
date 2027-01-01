import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/lumi_state_manager.dart';
import '../services/draggable_position_service.dart';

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
              _updatePosition(
                _dx + details.delta.dx,
                _dy + details.delta.dy,
              );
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
                child: Container(
                  width: widget.characterSize,
                  height: widget.characterSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.purple,
                      width: _isDragging ? 3 : 2,
                    ),
                    boxShadow: _isDragging
                        ? [
                            BoxShadow(
                              color: Colors.purple.withValues(alpha: 0.5),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 10,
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
              ),
            ),
          ),
        );
      },
    );
  }
}
