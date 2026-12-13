import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'athletic_theme.dart';

class ClubSplash extends StatelessWidget {
  const ClubSplash({required this.onRevealFinished, super.key});

  final VoidCallback onRevealFinished;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AthleticTheme.courtNavy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              AthleticTheme.courtAction,
              fit: BoxFit.cover,
              alignment: const Alignment(.45, 0),
              excludeFromSemantics: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xe605192d),
                    Color(0xba05192d),
                    AthleticTheme.courtNavy,
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(ClubSpace.xl),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: 'UB Volleyball Club. Апп ачаалж байна',
                    excludeSemantics: true,
                    child: reducedMotion
                        ? const _SplashLockup()
                        : TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 650),
                            curve: Curves.easeOutCubic,
                            onEnd: onRevealFinished,
                            child: const _SplashLockup(),
                            builder: (context, value, child) => Opacity(
                              opacity: .76 + .24 * value,
                              child: Transform.translate(
                                offset: Offset(0, 8 * (1 - value)),
                                child: child,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashLockup extends StatelessWidget {
  const _SplashLockup();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const ClubMark(size: 84),
      const SizedBox(height: ClubSpace.lg),
      Text(
        'UB Volleyball Club',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: ClubSpace.md),
      Container(
        width: ClubSpace.xxl,
        height: 3,
        decoration: BoxDecoration(
          color: AthleticTheme.brightGold,
          borderRadius: BorderRadius.circular(ClubRadius.sm),
        ),
      ),
      const SizedBox(height: ClubSpace.lg),
      Text(
        'Апп ачаалж байна',
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AthleticTheme.heroText),
      ),
    ],
  );
}
