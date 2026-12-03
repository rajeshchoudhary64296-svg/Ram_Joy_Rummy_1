import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home_placeholder_screen.dart';

class LoadingScreen extends StatefulWidget {
  final Widget? targetScreen;
  final Duration animationDuration;

  const LoadingScreen({
    super.key,
    this.targetScreen,
    this.animationDuration = const Duration(milliseconds: 3200),
  });

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _shimmerController;
  late Animation<double> _progressAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _shimmerAnimation;
  bool _hasNavigated = false;

  static const String backgroundAssetPath =
      'assets/images/loading page background icon .png';

  @override
  void initState() {
    super.initState();

    // Enable edge-to-edge transparent system bars
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();

    _progressAnimation = Tween<double>(begin: 0.05, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOutCubic,
      ),
    );

    _glowAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.linear,
      ),
    );

    _controller.addListener(() {
      setState(() {});
    });

    _shimmerController.addListener(() {
      setState(() {});
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateToTarget();
      }
    });

    _controller.forward();
  }

  void _navigateToTarget() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final nextWidget = widget.targetScreen ?? const HomePlaceholderScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => nextWidget,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progressValue = _progressAnimation.value;
    final progressPercent = (progressValue * 100).clamp(0, 100).toInt();

    return Scaffold(
      backgroundColor: const Color(0xFF140A05),
      body: Stack(
        children: [
          // Full-Screen Edge-to-Edge Background Image
          Positioned.fill(
            child: Image.asset(
              backgroundAssetPath,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/images/loading page background icon.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (context, e, st) {
                    return Image.asset(
                      'assets/images/loading_page_background.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    );
                  },
                );
              },
            ),
          ),

          // Responsive Foreground Content Overlay
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double screenWidth = constraints.maxWidth;
                final double maxContentWidth =
                    screenWidth > 600 ? 460 : screenWidth * 0.84;

                return Column(
                  children: [
                    const Spacer(flex: 14),

                    // Progress & Text Overlay Container
                    Center(
                      child: Container(
                        width: maxContentWidth,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Loading Text & Percentage Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Loading Joy Rummy...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFFFFDD0),
                                      letterSpacing: 1.5,
                                      shadows: [
                                        Shadow(
                                          color: const Color(0xFFFFD700)
                                              .withValues(alpha: 0.9 * _glowAnimation.value),
                                          blurRadius: 14,
                                        ),
                                        Shadow(
                                          color: const Color(0xFFFFFDD0)
                                              .withValues(alpha: 0.7),
                                          blurRadius: 4,
                                        ),
                                        const Shadow(
                                          color: Colors.black,
                                          offset: Offset(2, 2),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$progressPercent%',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFFFD700),
                                    letterSpacing: 1.0,
                                    shadows: [
                                      Shadow(
                                        color: const Color(0xFFFFD700)
                                            .withValues(alpha: 0.8 * _glowAnimation.value),
                                        blurRadius: 10,
                                      ),
                                      const Shadow(
                                        color: Colors.black,
                                        offset: Offset(2, 2),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Premium Glowing Gold Loading Bar
                            Container(
                              height: 26,
                              width: double.infinity,
                              padding: const EdgeInsets.all(3.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFF100702),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFFFD700),
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.9),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                  BoxShadow(
                                    color: const Color(0xFFFFD700).withValues(
                                        alpha: 0.5 * _glowAnimation.value),
                                    blurRadius: 14,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  LayoutBuilder(
                                    builder: (context, barConstraints) {
                                      final double barWidth =
                                          barConstraints.maxWidth * progressValue;

                                      return ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Stack(
                                          children: [
                                            // Vivid Casino Gold Progress Bar Fill
                                            Container(
                                              width: barWidth,
                                              height: double.infinity,
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFFFFF59D), // Light Gold Highlight
                                                    Color(0xFFFFD700), // Pure Gold
                                                    Color(0xFFFFB300), // Amber Gold
                                                    Color(0xFFFF8F00), // Deep Gold
                                                  ],
                                                  stops: [0.0, 0.35, 0.7, 1.0],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(0xFFFFD700)
                                                        .withValues(alpha: 0.9),
                                                    blurRadius: 12,
                                                    spreadRadius: 2,
                                                  ),
                                                ],
                                              ),
                                            ),

                                            // Moving Shimmer Beam
                                            if (barWidth > 0)
                                              Positioned(
                                                left: barWidth * _shimmerAnimation.value,
                                                top: 0,
                                                bottom: 0,
                                                width: 65,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      colors: [
                                                        Colors.white.withValues(alpha: 0.0),
                                                        Colors.white.withValues(alpha: 0.7),
                                                        Colors.white.withValues(alpha: 0.0),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),

                                            // Glass Reflection Top Edge
                                            Positioned(
                                              top: 0,
                                              left: 0,
                                              right: 0,
                                              height: 9,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      Colors.white.withValues(alpha: 0.45),
                                                      Colors.white.withValues(alpha: 0.0),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
