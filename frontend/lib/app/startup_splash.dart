import 'dart:async';

import 'package:flutter/material.dart';

/// A short Flutter-owned startup screen used after Android's mandatory system
/// splash. It allows the logo to be visibly larger than Android 12's fixed
/// native splash-icon container.
class StartupSplash extends StatefulWidget {
  const StartupSplash({super.key, required this.next});

  final WidgetBuilder next;

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (context, __, ___) => widget.next(context),
          transitionDuration: const Duration(milliseconds: 180),
          reverseTransitionDuration: Duration.zero,
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final logoWidth = (constraints.maxWidth * 0.72)
                .clamp(240.0, 520.0)
                .toDouble();
            return Center(
              child: SizedBox(
                width: logoWidth,
                height: logoWidth / 2,
                child: Image.asset(
                  // The 2:1 box intentionally crops the source image's
                  // surrounding whitespace while preserving the artwork.
                  'assets/brand/mindfood_logo.png',
                  fit: BoxFit.cover,
                  semanticLabel: 'MindFood Caraga',
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
