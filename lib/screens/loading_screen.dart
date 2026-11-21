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
      'assets/images/loading_page_background.png';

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

    return Scaffold(
      backgroundColor: const Color(0xFF1B0E07), // Dark wood base
      body: Stack(
        children: [
          // Full-Screen Edge-to-Edge Artwork (Fills entire screen from top to bottom)
          Positioned.fill(
            child: Image.asset(
              backgroundAssetPath,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      'Missing background asset:\n$backgroundAssetPath',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Dynamic Flutter Overlay: Premium Unity-Style Loading Component
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double screenWidth = constraints.maxWidth;
                final double maxContentWidth =
                    screenWidth > 600 ? 480 : screenWidth * 0.84;

                return Column(
                  children: [
                    const Spacer(flex: 12),

                    // Progress Component positioned neatly near bottom
                    Center(
                      child: Container(
                        width: maxContentWidth,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Premium Game-Style "Loading..." Typography
                            Text(
                              'Loading...',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFFFFDD0),
                                letterSpacing: 2.5,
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
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Premium Glowing Unity-Style Loading Bar
                            Container(
                              height: 28,
                              width: double.infinity,
                              padding: const EdgeInsets.all(3.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF140A05), // Dark carved wood slot
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFFFD700), // Polished gold border
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.9),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                  BoxShadow(
                                    color: const Color(0xFFFFD700).withValues(
                                        alpha: 0.45 * _glowAnimation.value),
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
                                            // Vivid Neon-Green Progress Fill
                                            Container(
                                              width: barWidth,
                                              height: double.infinity,
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFF00FF87), // Electric neon green
                                                    Color(0xFF60EFF0), // Cyan green highlight
                                                    Color(0xFF00E676), // Bright neon green
                                                    Color(0xFF00C853), // Deep gaming green
                                                  ],
                                                  stops: [0.0, 0.35, 0.7, 1.0],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(0xFF00FF87)
                                                        .withValues(alpha: 0.9),
                                                    blurRadius: 14,
                                                    spreadRadius: 2,
                                                  ),
                                                ],
                                              ),
                                            ),

                                            // Moving Light Highlight / Shimmer Beam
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

                                            // Glossy Glass Top Reflection Highlight
                                            Positioned(
                                              top: 0,
                                              left: 0,
                                              right: 0,
                                              height: 10,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      Colors.white.withValues(alpha: 0.4),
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

                    const SizedBox(height: 20),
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
