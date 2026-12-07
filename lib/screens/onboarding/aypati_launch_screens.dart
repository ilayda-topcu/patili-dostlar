import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:patili_dostlar/widgets/aypati_brand.dart';

class AyPatiLaunchGate extends StatefulWidget {
  final bool loading;
  final Widget mainScreen;
  final Duration minimumSplashDuration;

  const AyPatiLaunchGate({
    super.key,
    required this.loading,
    required this.mainScreen,
    this.minimumSplashDuration = const Duration(milliseconds: 1600),
  });

  @override
  State<AyPatiLaunchGate> createState() => _AyPatiLaunchGateState();
}

class _AyPatiLaunchGateState extends State<AyPatiLaunchGate> {
  bool _minimumSplashElapsed = false;
  Timer? _minimumSplashTimer;

  @override
  void initState() {
    super.initState();
    _minimumSplashTimer = Timer(widget.minimumSplashDuration, () {
      if (!mounted) return;
      setState(() => _minimumSplashElapsed = true);
    });
  }

  @override
  void dispose() {
    _minimumSplashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 360),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: widget.loading || !_minimumSplashElapsed
        ? const AyPatiSplashScreen(key: ValueKey('launch-splash'))
        : KeyedSubtree(
            key: const ValueKey('launch-main'),
            child: widget.mainScreen,
          ),
  );
}

class AyPatiSplashScreen extends StatefulWidget {
  const AyPatiSplashScreen({super.key});

  @override
  State<AyPatiSplashScreen> createState() => _AyPatiSplashScreenState();
}

class _AyPatiSplashScreenState extends State<AyPatiSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _fadeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);
  late final AnimationController _pawController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    _pawController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AyPatiPalette.background,
    body: Stack(
      children: [
        const Positioned.fill(child: AyPatiLaunchBackdrop()),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final verticalPadding = constraints.maxHeight < 630 ? 8.0 : 18.0;
              final logoSize = math.min(184.0, constraints.maxWidth * 0.48);
              final illustrationHeight = math.min(
                275.0,
                constraints.maxHeight * 0.4,
              );
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: verticalPadding,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      constraints.maxHeight - verticalPadding * 2,
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FadeTransition(
                          opacity: CurvedAnimation(
                            parent: _fadeController,
                            curve: Curves.easeInOut,
                          ),
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.97, end: 1.02)
                                .animate(
                                  CurvedAnimation(
                                    parent: _pulseController,
                                    curve: Curves.easeInOut,
                                  ),
                                ),
                            child: PatiliDostlarLogo(
                              size: logoSize,
                              showWordmark: true,
                              showSlogan: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const _LaunchHeartDivider(),
                        const SizedBox(height: 4),
                        PatiliDostlarIllustration(height: illustrationHeight),
                        const SizedBox(height: 6),
                        _WalkingPawLoader(animation: _pawController),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _WalkingPawLoader extends StatelessWidget {
  final Animation<double> animation;

  const _WalkingPawLoader({required this.animation});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Pati izleriyle yükleniyor',
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 84,
            height: 34,
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, _) => Stack(
                children: List.generate(4, (index) {
                  final phase = (animation.value - index / 4 + 1) % 1;
                  final stamp = (1 - phase / 0.2).clamp(0.0, 1.0);
                  final footprintColor = Color.lerp(
                    AyPatiPalette.accent,
                    AyPatiPalette.logo,
                    stamp,
                  )!;
                  return Positioned(
                    left: index * 19.0,
                    top: index.isEven ? 10 : 1,
                    child: Transform.translate(
                      offset: Offset(0, (1 - stamp) * 2),
                      child: Transform.rotate(
                        angle: index.isEven ? -0.3 : 0.3,
                        child: Opacity(
                          opacity: 0.28 + stamp * 0.72,
                          child: Icon(
                            Icons.pets_rounded,
                            size: 19,
                            color: footprintColor,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Yükleniyor...',
            style: TextStyle(
              color: AyPatiPalette.text,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _LaunchHeartDivider extends StatelessWidget {
  const _LaunchHeartDivider();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 52,
        height: 1.5,
        color: AyPatiPalette.logo.withValues(alpha: 0.8),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Icon(
          Icons.favorite_rounded,
          size: 18,
          color: AyPatiPalette.logo,
        ),
      ),
      Container(
        width: 52,
        height: 1.5,
        color: AyPatiPalette.logo.withValues(alpha: 0.8),
      ),
    ],
  );
}

class AyPatiWelcomeScreen extends StatelessWidget {
  final Future<void> Function() onStart;
  final Future<void> Function() onContinue;

  const AyPatiWelcomeScreen({
    super.key,
    required this.onStart,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AyPatiPalette.background,
    body: Stack(
      children: [
        const Positioned.fill(child: AyPatiLaunchBackdrop()),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final logoSize = math.min(112.0, constraints.maxWidth * 0.31);
              final illustrationHeight = math.min(
                250.0,
                math.max(150.0, constraints.maxHeight * 0.3),
              );
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: compact ? 10 : 18,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - (compact ? 20 : 36),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PatiliDostlarLogo(
                            size: logoSize,
                            showWordmark: true,
                            showSlogan: true,
                          ),
                          SizedBox(height: compact ? 4 : 12),
                          PatiliDostlarIllustration(height: illustrationHeight),
                          SizedBox(height: compact ? 2 : 8),
                          Text(
                            'Minik dostunun sağlığı, hep yanında.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AyPatiPalette.text,
                              fontSize: compact ? 23 : 26,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Bakım, sağlık kayıtları ve hatırlatmalar tek yerde.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AyPatiPalette.text,
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: compact ? 16 : 22),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton.icon(
                              onPressed: onStart,
                              icon: const Icon(Icons.pets_rounded),
                              label: const Text('Hemen Başla'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AyPatiPalette.logo,
                                foregroundColor: AyPatiPalette.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: onContinue,
                              icon: const Icon(Icons.person_outline_rounded),
                              label: const Text('Devam Et'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AyPatiPalette.logo,
                                side: const BorderSide(
                                  color: AyPatiPalette.logo,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: onContinue,
                            style: TextButton.styleFrom(
                              foregroundColor: AyPatiPalette.logo,
                              minimumSize: const Size(48, 48),
                            ),
                            child: const Text(
                              'Hesapsız, yerel olarak devam et',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Veriler bu cihazda saklanır.',
                            style: TextStyle(
                              color: AyPatiPalette.text,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Patili dostlarınız için daha mutlu bir yaşam.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AyPatiPalette.logo,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
