import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../widgets/heritagebot_logo.dart';
import 'heritage_intro_screen.dart';

class HeritageSplashScreen extends StatefulWidget {
  final Widget nextScreen;

  const HeritageSplashScreen({super.key, required this.nextScreen});

  @override
  State<HeritageSplashScreen> createState() => _HeritageSplashScreenState();
}

class _HeritageSplashScreenState extends State<HeritageSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 1, curve: Curves.easeOutCubic),
    );

    _scale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.86, curve: Curves.easeOutBack),
      ),
    );

    _slide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.15, 1, curve: Curves.easeOutCubic),
          ),
        );

    unawaited(_controller.forward());
    unawaited(_continueAfterSplash());
  }

  Future<void> _continueAfterSplash() async {
    await Future<void>.delayed(const Duration(milliseconds: 2850));
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 620),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: HeritageIntroScreen(nextScreen: widget.nextScreen),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF160B07),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/heritage_intro_3.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF4A2A1B),
                      Color(0xFF392317),
                      Color(0xFF100905),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xF22D1A11),
                    Color(0xC92D1A11),
                    Color(0x4D24140D),
                    Color(0x281A0F0A),
                  ],
                  stops: [0, 0.42, 0.72, 1],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned(
            top: -70,
            right: -55,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: -0.25,
                child: Container(
                  width: 290,
                  height: 120,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.17),
                      width: 1.2,
                    ),
                    borderRadius: BorderRadius.circular(80),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 34, 28, 34),
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slide,
                  child: Column(
                    children: [
                      const Spacer(flex: 3),
                      ScaleTransition(
                        scale: _scale,
                        child: const HeritageBotLogo(
                          size: 118,
                          showName: false,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'HeritageBot',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'serif',
                          fontSize: 40,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.45,
                          shadows: [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 18,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 1,
                            color: AppColors.gold.withValues(alpha: 0.78),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Icon(
                              Icons.local_florist_rounded,
                              size: 16,
                              color: AppColors.gold,
                            ),
                          ),
                          Container(
                            width: 56,
                            height: 1,
                            color: AppColors.gold.withValues(alpha: 0.78),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'AI-Powered Heritage Exploration',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.25,
                        ),
                      ),
                      const Spacer(flex: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC20130C),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.22),
                          ),
                        ),
                        child: const Text(
                          'CEBU  •  HISTORY  •  CULTURE',
                          style: TextStyle(
                            color: Color(0xFFF1E5D6),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
