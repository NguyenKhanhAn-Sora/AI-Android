import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LumiSplashScreen extends StatelessWidget {
  const LumiSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: const Color(0xFF10051D),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF10051D),
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.15),
              radius: 1.05,
              colors: [Color(0xFF32174E), Color(0xFF10051D)],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final imageSize = math.min(
                  168.0,
                  math.min(
                    constraints.maxWidth * 0.42,
                    constraints.maxHeight * 0.32,
                  ),
                );
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.7, end: 1),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 520),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => Opacity(
                          key: const ValueKey('lumi-splash-appearance'),
                          opacity: value,
                          child: Transform.scale(
                            scale: 0.94 + value * 0.06,
                            child: child,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 24,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: imageSize,
                                height: imageSize,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    imageSize * 0.24,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFAD6AFF)
                                          .withValues(alpha: 0.35),
                                      blurRadius: 48,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    imageSize * 0.24,
                                  ),
                                  child: Image.asset(
                                    'assets/images/lumi_splash.png',
                                    fit: BoxFit.cover,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              const Text(
                                'Lumi AI',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Người bạn đồng hành của cậu',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFFD8C7EE),
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
