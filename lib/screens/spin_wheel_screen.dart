import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/audio_manager.dart';
import '../services/user_session_service.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class SpinWheelScreen extends StatefulWidget {
  const SpinWheelScreen({super.key});

  @override
  State<SpinWheelScreen> createState() => _SpinWheelScreenState();
}

class _SpinWheelScreenState extends State<SpinWheelScreen>
    with TickerProviderStateMixin {
  final UserSessionService _session = UserSessionService();
  final Random _random = Random();

  late AnimationController _spinAnimationController;
  late Animation<double> _spinAnimation;

  late AnimationController _pulseAnimationController;
  late Animation<double> _pulseAnimation;

  // 8 Deep Casino Color Wheel Segments
  final List<WheelSegment> _segments = const [
    WheelSegment(label: '100 Coins', coins: 100, color: Color(0xFF4A148C)), // Deep Purple (Index 0)
    WheelSegment(label: '250 Coins', coins: 250, color: Color(0xFF880E4F)), // Burgundy (Index 1)
    WheelSegment(label: '500 Coins', coins: 500, color: Color(0xFFB71C1C)), // Crimson Red (Index 2)
    WheelSegment(label: '750 Coins', coins: 750, color: Color(0xFF0D47A1)), // Royal Blue (Index 3)
    WheelSegment(label: '1000 Coins', coins: 1000, color: Color(0xFF1B5E20)), // Emerald Green (Index 4)
    WheelSegment(label: '1500 Coins', coins: 1500, color: Color(0xFFFF6F00)), // Deep Amber (Index 5)
    WheelSegment(label: '2000 Coins', coins: 2000, color: Color(0xFF311B92)), // Indigo (Index 6)
    WheelSegment(label: 'MAX JACKPOT!', coins: 2500, color: Color(0xFF880E4F)), // Dark Magenta (Index 7)
  ];

  int _freeSpinsRemaining = 3; // Displays 3/3, 2/3, 1/3, 0/3
  bool _isSpinning = false;
  bool _isLoadingAd = false;
  bool _isExtraAdLoading = false;
  double _currentRotation = 0;
  int _pendingWinCoins = 0;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Enforce Portrait orientation for Spin Wheel game
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Spin animation controller
    _spinAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _spinAnimation = CurvedAnimation(
      parent: _spinAnimationController,
      curve: Curves.easeOutCubic,
    );

    _spinAnimationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onSpinCompleted();
      }
    });

    // Gentle idle pulse animation for spin button
    _pulseAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(
        parent: _pulseAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _spinAnimationController.dispose();
    _pulseAnimationController.dispose();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  // Spin Action Trigger
  void _handleSpin() {
    if (_isSpinning || _isLoadingAd) return;

    // Direct Rewarded Ad Trigger when 3 free spins are exhausted (0/3 remaining)
    if (_freeSpinsRemaining <= 0) {
      _triggerDirectRewardedAd();
      return;
    }

    _startSpinAnimation();
  }

  void _triggerDirectRewardedAd() {
    setState(() {
      _isLoadingAd = true;
    });

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) {
        if (mounted) {
          setState(() {
            _isLoadingAd = false;
            _freeSpinsRemaining = 3;
          });
          _startSpinAnimation();
        }
      },
      onDismissed: () {
        if (mounted) {
          setState(() {
            _isLoadingAd = false;
          });
        }
      },
    );
  }

  // Accurately calculated wheel rotation aligned to top 12 o'clock flapper pointer
  void _startSpinAnimation() {
    AudioManager().playSpinButton();
    setState(() {
      _freeSpinsRemaining--;
      _isSpinning = true;
    });

    final int targetSegmentIndex = _random.nextInt(_segments.length);
    final double sweepAngle = 2 * pi / _segments.length;
    final double targetSegmentCenter = targetSegmentIndex * sweepAngle + (sweepAngle / 2);

    // Top flapper pointer is fixed at 12 o'clock (270 degrees or 3*pi/2)
    const double topPointerAngle = 3 * pi / 2;

    double targetDelta = (topPointerAngle - targetSegmentCenter - (_currentRotation % (2 * pi))) % (2 * pi);
    if (targetDelta < 0) {
      targetDelta += 2 * pi;
    }

    // Add 8 full clockwise turns
    final double totalRotationDelta = 2 * pi * 8 + targetDelta;
    final double endRotation = _currentRotation + totalRotationDelta;

    _spinAnimation = Tween<double>(
      begin: _currentRotation,
      end: endRotation,
    ).animate(CurvedAnimation(
      parent: _spinAnimationController,
      curve: Curves.easeOutCubic,
    ));

    _spinAnimationController.forward(from: 0.0);
  }

  // Determines exact visual segment positioned under the top 12 o'clock pointer upon completion
  void _onSpinCompleted() {
    final double finalRotation = _spinAnimation.value;
    final double normalizedRotation = finalRotation % (2 * pi);
    const double topPointerAngle = 3 * pi / 2;

    double angleAtPointer = (topPointerAngle - normalizedRotation) % (2 * pi);
    if (angleAtPointer < 0) {
      angleAtPointer += 2 * pi;
    }

    final double sweepAngle = 2 * pi / _segments.length;
    final int winningIndex = (angleAtPointer / sweepAngle).floor() % _segments.length;
    final actualWinningSegment = _segments[winningIndex];

    setState(() {
      _isSpinning = false;
      _currentRotation = normalizedRotation;
    });

    _pendingWinCoins = actualWinningSegment.coins;
    AudioManager().playWheelWin();
    _showCollectRewardPopup(actualWinningSegment);
  }

  // Requirement 2: Direct Extra Spin Rewarded Ad (Portrait Orientation & Single Reward Call)
  void _handleExtraSpinAd() {
    if (_isExtraAdLoading || _isSpinning) return;

    setState(() {
      _isExtraAdLoading = true;
    });

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) {
        if (mounted) {
          setState(() {
            _isExtraAdLoading = false;
            _freeSpinsRemaining++; // Grant exactly 1 extra spin
          });
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF1E381E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF00E676), width: 1.5),
              ),
              content: const Text(
                '1 Extra Spin granted successfully! 🎡✨',
                style: TextStyle(color: Color(0xFFFFFDD0)),
              ),
            ),
          );
        }
      },
      onDismissed: () {
        if (mounted) {
          setState(() {
            _isExtraAdLoading = false;
          });
        }
      },
    );
  }

  // Premium Reward Popup with COLLECT Button
  void _showCollectRewardPopup(WheelSegment segment) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 310,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38081C), Color(0xFF1E040E)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD700), width: 2.8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.45),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/Glossy Gold Coin Stacks with Stars.png',
                  width: 64,
                  height: 64,
                ),
                const SizedBox(height: 8),
                const Text(
                  'CONGRATULATIONS!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                    letterSpacing: 1.2,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        offset: Offset(2, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'YOU WON ${segment.label}!',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFFDD0),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 140,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: () async {
                      AudioManager().playCoinCollect();
                      final amountToCredit = _pendingWinCoins;
                      _pendingWinCoins = 0;
                      if (amountToCredit > 0) {
                        await _session.addCoins(amountToCredit);
                      }
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD700),
                      foregroundColor: const Color(0xFF1B0E07),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 5,
                    ),
                    child: const Text(
                      'COLLECT',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B0E07),
      body: Stack(
        children: [
          // Original Clean Brushed-Wood Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2D1E16), Color(0xFF1A0F0A)],
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // 1. Top Header Bar
                  _buildTopHeaderBar(),

                  // 2. Very Large Original Spin Wheel Logo PNG (spin wheel.png)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    child: Image.asset(
                      'assets/images/spin wheel.png',
                      height: 72,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          'assets/images/Spin Wheel Game Banner.png',
                          height: 64,
                          fit: BoxFit.contain,
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 6),

                  // 3. Huge 3D Casino Spin Wheel with Large Flapper Pointer
                  Center(
                    child: SizedBox(
                      width: 320,
                      height: 320,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer Gold Metallic Light Ring with Glowing LED Bulbs
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFFD700),
                                width: 7.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD700)
                                      .withValues(alpha: 0.55),
                                  blurRadius: 22,
                                  spreadRadius: 4,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.8),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                          ),

                          // Animated Rotating Wheel
                          AnimatedBuilder(
                            animation: _spinAnimation,
                            builder: (context, child) {
                              final rotationValue = _spinAnimationController.isAnimating
                                  ? _spinAnimation.value
                                  : _currentRotation;
                              return Transform.rotate(
                                angle: rotationValue,
                                child: CustomPaint(
                                  size: const Size(304, 304),
                                  painter: WheelPainter(segments: _segments),
                                ),
                              );
                            },
                          ),

                          // Center Golden Crown Hub
                          Container(
                            width: 60,
                            height: 60,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFE082), Color(0xFFB8860B)],
                              ),
                              border: Border.all(
                                color: const Color(0xFFFFD700),
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.7),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/jackpot game/Glossy Golden Royal Crown Icon.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.stars_rounded,
                                  color: Color(0xFF1B0E07),
                                  size: 34,
                                );
                              },
                            ),
                          ),

                          // Large 3D Metallic Golden Flapper Pointer at Top
                          Positioned(
                            top: -6,
                            child: CustomPaint(
                              size: const Size(36, 44),
                              painter: LargeWheelPointerPainter(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 4. Large Original Circular SPIN Button PNG + Free Spin Counter
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        // Free Spin Counter Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF38081C),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFFFD700),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            'FREE SPINS: $_freeSpinsRemaining/3',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFD700),
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Enlarged Original Circular SPIN Button PNG (84x84px) with Pulsing Scale Animation
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: InkWell(
                            onTap: _isSpinning ? null : _handleSpin,
                            borderRadius: BorderRadius.circular(42),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFFD700)
                                        .withValues(alpha: 0.5),
                                    blurRadius: 18,
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/jackpot game/Glossy Gold Spin Button.png',
                                width: 84,
                                height: 84,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 84,
                                    height: 84,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF00E676),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'SPIN',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                          color: Color(0xFF1B0E07),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 5. Responsive Extra Spin Button: WATCH AD – GET 1 EXTRA SPIN (Direct Rewarded Ad)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: InkWell(
                      onTap: _isExtraAdLoading ? null : _handleExtraSpinAd,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1A237E), Color(0xFF0D47A1)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFFFD700),
                            width: 2.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.7),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                            BoxShadow(
                              color: const Color(0xFFFFD700)
                                  .withValues(alpha: 0.3),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.video_library_rounded,
                                color: Color(0xFFFFD700),
                                size: 22,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'WATCH AD – GET 1 EXTRA SPIN',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFFFFDD0),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 6. Google AdMob Native Advanced Test Ad Component (Requirement 3)
                  const AdMobNativeWidget(height: 110),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Top Header Bar
  Widget _buildTopHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          // Back Button
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFB8860B)],
                ),
                border: Border.all(
                  color: const Color(0xFFFFD700),
                  width: 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.7),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF201008),
                size: 24,
              ),
            ),
          ),

          const Spacer(),

          // Coin Balance Container
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ShopScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4A1026), Color(0xFF2C0A16)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD700),
                  width: 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 22,
                    height: 22,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_session.coinBalance}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Image.asset(
                    'assets/images/Glossy Green Plus Button with Gold Rim.png',
                    width: 20,
                    height: 20,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Settings Button
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF5A122E), Color(0xFF320819)],
                ),
                border: Border.all(
                  color: const Color(0xFFFFD700),
                  width: 2.0,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/images/Glossy Golden 3D Gear Icon.png',
                  width: 26,
                  height: 26,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WheelSegment {
  final String label;
  final int coins;
  final Color color;

  const WheelSegment({
    required this.label,
    required this.coins,
    required this.color,
  });
}

// Custom Painter for Casino Wheel Segments & Text Labels
class WheelPainter extends CustomPainter {
  final List<WheelSegment> segments;

  WheelPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweepAngle = 2 * pi / segments.length;

    for (int i = 0; i < segments.length; i++) {
      final startAngle = i * sweepAngle;

      final paint = Paint()
        ..color = segments[i].color
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Segment Gold Divider Line
      final linePaint = Paint()
        ..color = const Color(0xFFFFD700)
        ..strokeWidth = 2.0;

      final x = center.dx + radius * cos(startAngle);
      final y = center.dy + radius * sin(startAngle);
      canvas.drawLine(center, Offset(x, y), linePaint);

      // Text Label
      final textAngle = startAngle + sweepAngle / 2;
      final textRadius = radius * 0.65;
      final textX = center.dx + textRadius * cos(textAngle);
      final textY = center.dy + textRadius * sin(textAngle);

      canvas.save();
      canvas.translate(textX, textY);
      canvas.rotate(textAngle + pi / 2);

      final textPainter = TextPainter(
        text: TextSpan(
          text: segments[i].label,
          style: const TextStyle(
            color: Color(0xFFFFFDD0),
            fontSize: 10,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 2,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant WheelPainter oldDelegate) {
    return oldDelegate.segments != segments;
  }
}

// Custom Painter for Large 3D Casino Flapper Pointer with Ruby Gem Detail
class LargeWheelPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path();
    path.moveTo(size.width / 2, size.height); // Bottom tip pointing down into wheel
    path.lineTo(0, 0); // Top left
    path.lineTo(size.width, 0); // Top right
    path.close();

    // Metallic Gold Body Gradient
    final Paint goldPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFDD0), Color(0xFFFFD700), Color(0xFFB8860B)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, goldPaint);

    // Gold Border Stroke
    final Paint strokePaint = Paint()
      ..color = const Color(0xFF5C4000)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, strokePaint);

    // Center Ruby Red Gem Detail
    final Paint rubyPaint = Paint()
      ..color = const Color(0xFFD32F2F)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.35),
      size.width * 0.22,
      rubyPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
