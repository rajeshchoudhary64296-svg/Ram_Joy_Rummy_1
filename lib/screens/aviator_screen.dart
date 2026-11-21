import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/audio_manager.dart';
import '../services/user_session_service.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

enum AviatorState {
  waiting,
  flying,
  crashed,
}

class AviatorScreen extends StatefulWidget {
  const AviatorScreen({super.key});

  @override
  State<AviatorScreen> createState() => _AviatorScreenState();
}

class _AviatorScreenState extends State<AviatorScreen>
    with TickerProviderStateMixin {
  final UserSessionService _session = UserSessionService();
  final Random _random = Random();

  late AnimationController _placeBetPulseController;
  late Animation<double> _placeBetPulseAnimation;

  late AnimationController _extraBetPulseController;
  late Animation<double> _extraBetPulseAnimation;

  AviatorState _gameState = AviatorState.waiting;
  double _currentMultiplier = 1.00;
  double _crashTargetMultiplier = 2.50;
  double _flightProgress = 0.0;
  Timer? _flightTimer;

  // Bet 1 & Bet 2 State
  int _bet1Amount = 100;
  int _bet2Amount = 500;
  bool _bet1Selected = true;
  bool _bet2Selected = false;

  bool _bet1CashedOut = false;
  bool _bet2CashedOut = false;
  double _bet1CashOutMultiplier = 0.0;
  double _bet2CashOutMultiplier = 0.0;
  int _bet1WinCoins = 0;
  int _bet2WinCoins = 0;

  int _pendingWinCoins = 0;
  bool _isCollectingWin = false;

  int _freeBetsRemaining = 3;
  late List<double> _recentMultipliers;
  ui.Image? _planeImage;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);
    _loadPlaneImage();

    // Enforce Landscape orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Continuous pulse & bounce animation for PLACE BET button
    _placeBetPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _placeBetPulseAnimation = Tween<double>(begin: 0.96, end: 1.05).animate(
      CurvedAnimation(
        parent: _placeBetPulseController,
        curve: Curves.easeInOut,
      ),
    );

    // Continuous plush bounce & scale animation for EXTRA BET WATCH AD button
    _extraBetPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _extraBetPulseAnimation = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(
        parent: _extraBetPulseController,
        curve: Curves.easeInOut,
      ),
    );

    // Initial recent rounds history
    _recentMultipliers = [1.32, 2.87, 1.18, 3.56, 1.09, 2.45, 4.21, 1.76, 2.63, 5.00];
  }

  Future<void> _loadPlaneImage() async {
    try {
      final ByteData data = await rootBundle
          .load('assets/images/avitor game/Glossy Red Propeller Plane.png');
      final ui.Codec codec =
          await ui.instantiateImageCodec(data.buffer.asUint8List());
      final ui.FrameInfo fi = await codec.getNextFrame();
      if (mounted) {
        setState(() {
          _planeImage = fi.image;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _flightTimer?.cancel();
    _placeBetPulseController.dispose();
    _extraBetPulseController.dispose();

    // Restore Portrait orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  bool _isExiting = false;

  Future<void> _handleExitGame() async {
    if (_isExiting) return;
    _isExiting = true;

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    await Future.delayed(const Duration(milliseconds: 60));

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  // Adjust Bet Amounts
  void _adjustBet1(int delta) {
    if (_gameState == AviatorState.flying) return;
    setState(() {
      _bet1Amount = (_bet1Amount + delta).clamp(10, 5000);
    });
  }

  void _adjustBet2(int delta) {
    if (_gameState == AviatorState.flying) return;
    setState(() {
      _bet2Amount = (_bet2Amount + delta).clamp(10, 5000);
    });
  }

  // Checkbox Select Toggles
  void _toggleBet1Selection() {
    if (_gameState == AviatorState.flying) return;
    setState(() {
      _bet1Selected = !_bet1Selected;
    });
  }

  void _toggleBet2Selection() {
    if (_gameState == AviatorState.flying) return;
    setState(() {
      _bet2Selected = !_bet2Selected;
    });
  }

  // Master PLACE BET Button Action
  void _handleMasterPlaceBet() {
    if (_gameState == AviatorState.flying) return;

    if (_freeBetsRemaining <= 0) {
      _showRewardedAdPlaceholderDialog();
      return;
    }

    int totalRequiredCoins = 0;
    if (_bet1Selected) totalRequiredCoins += _bet1Amount;
    if (_bet2Selected) totalRequiredCoins += _bet2Amount;

    if (totalRequiredCoins > _session.coinBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF4A1010),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
          content: Text(
            'Need ${totalRequiredCoins - _session.coinBalance} more coins!',
            style: const TextStyle(color: Color(0xFFFFFDD0)),
          ),
        ),
      );
      return;
    }

    if (totalRequiredCoins > 0) {
      _session.buyShopItem('aviator_round_bet', totalRequiredCoins);
    }

    // Deduct free bet
    setState(() {
      _freeBetsRemaining--;
    });

    _startFlightRound();
  }

  Future<void> _restoreGameOrientation() async {
    if (mounted) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  bool _isAdLaunching = false;

  // Requirement 3: Extra Bet Watch Ad Action (Portrait Ad Presentation)
  void _handleExtraBetAd() {
    if (_isAdLaunching) return;

    setState(() {
      _isAdLaunching = true;
    });

    AdMobService().showRewardedAd(
      isLandscape: false,
      onRewardEarned: (amount) async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
            _freeBetsRemaining++; // Grant 1 extra free bet
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF1E381E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF00E676), width: 1.5),
              ),
              content: const Text(
                '1 Extra Free Bet granted successfully! ✈️✨',
                style: TextStyle(color: Color(0xFFFFFDD0)),
              ),
            ),
          );
        }
      },
      onDismissed: () async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
          });
        }
      },
    );
  }

  // Start Flight Round
  void _startFlightRound() {
    if (_gameState == AviatorState.flying) return;

    _crashTargetMultiplier = 1.10 + (_random.nextDouble() * 3.90);
    AudioManager().playAviatorTakeoff();

    setState(() {
      _gameState = AviatorState.flying;
      _currentMultiplier = 1.00;
      _flightProgress = 0.0;
      _bet1CashedOut = false;
      _bet2CashedOut = false;
      _bet1WinCoins = 0;
      _bet2WinCoins = 0;
      _pendingWinCoins = 0;
    });

    _flightTimer?.cancel();
    _flightTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _flightProgress += 0.015;
        _currentMultiplier += 0.04;

        if (_currentMultiplier >= _crashTargetMultiplier) {
          _triggerPlaneCrash();
        }
      });
    });
  }

  // Individual Cash Out Actions
  void _cashOutBet1() {
    if (_gameState != AviatorState.flying || !_bet1Selected || _bet1CashedOut) {
      return;
    }

    final winCoins = (_bet1Amount * _currentMultiplier).round();
    _pendingWinCoins += winCoins;

    AudioManager().vibrateHeavy();
    AudioManager().playWinFanfare();

    setState(() {
      _bet1CashedOut = true;
      _bet1CashOutMultiplier = _currentMultiplier;
      _bet1WinCoins = winCoins;
    });
  }

  void _cashOutBet2() {
    if (_gameState != AviatorState.flying || !_bet2Selected || _bet2CashedOut) {
      return;
    }

    final winCoins = (_bet2Amount * _currentMultiplier).round();
    _pendingWinCoins += winCoins;

    AudioManager().vibrateHeavy();
    AudioManager().playWinFanfare();

    setState(() {
      _bet2CashedOut = true;
      _bet2CashOutMultiplier = _currentMultiplier;
      _bet2WinCoins = winCoins;
    });
  }

  // Plane Crash Action
  void _triggerPlaneCrash() {
    _flightTimer?.cancel();
    AudioManager().vibrateHeavy();
    AudioManager().playAviatorCrash();

    setState(() {
      _gameState = AviatorState.crashed;
      _currentMultiplier = _crashTargetMultiplier;
      _flightProgress = 1.0;

      _recentMultipliers.insert(0, _crashTargetMultiplier);
      if (_recentMultipliers.length > 10) {
        _recentMultipliers.removeLast();
      }
    });

    if (_pendingWinCoins > 0 && mounted) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted && _pendingWinCoins > 0) {
          _showAviatorWinningPopup();
        }
      });
    }
  }

  // Premium Aviator WINNING REWARD POPUP Modal
  void _showAviatorWinningPopup() {
    if (_pendingWinCoins <= 0) return;
    final int winCoinsToCollect = _pendingWinCoins;

    AudioManager().playPopupOpen();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
          child: Container(
            width: 320,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38081C), Color(0xFF1E040E)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD700), width: 2.8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.55),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 68,
                    height: 68,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '🎉 YOU WIN!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD700),
                      letterSpacing: 1.2,
                      shadows: [
                        Shadow(
                          color: Color(0xFFFFD700),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '+$winCoinsToCollect Coins',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: 150,
                    height: 42,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_isCollectingWin) return;
                        _isCollectingWin = true;

                        await _session.addCoins(winCoinsToCollect);
                        AudioManager().playCoinCollect();
                        AudioManager().vibrateHeavy();

                        if (mounted) {
                          setState(() {
                            _pendingWinCoins = 0;
                            _isCollectingWin = false;
                          });
                        }

                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }

                        if (mounted) {
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF1E381E),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: Color(0xFF00E676), width: 1.5),
                              ),
                              content: Text(
                                '+$winCoinsToCollect Coins added to wallet! 🪙✨',
                                style: const TextStyle(
                                  color: Color(0xFFFFFDD0),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E676),
                        foregroundColor: const Color(0xFF1B0E07),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 6,
                      ),
                      child: const Text(
                        'COLLECT',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Requirement 3: Rewarded Ad Refill Callback (Portrait Ad Presentation)
  void onRefillAdCompleted() async {
    await _restoreGameOrientation();
    if (mounted) {
      setState(() {
        _freeBetsRemaining = 3; // Reset counter to 3/3
      });
    }
  }

  void _showRewardedAdPlaceholderDialog() {
    if (_isAdLaunching) return;

    setState(() {
      _isAdLaunching = true;
    });

    AdMobService().showRewardedAd(
      isLandscape: false,
      onRewardEarned: (amount) async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
            _freeBetsRemaining = 3; // Reset counter to 3/3
          });
        }
      },
      onDismissed: () async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleExitGame();
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          if (orientation != Orientation.landscape) {
            return Container(
              color: const Color(0xFF1B0E07),
              child: const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFFFFD700),
                ),
              ),
            );
          }

          return Scaffold(
            backgroundColor: const Color(0xFF1B0E07),
            body: Stack(
              children: [
                // Original Aviator Background Image
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/avitor game/background avitor.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/images/background.png',
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // 1. Top Header Bar (Back button, Aviator Emblem, Coin Balance, Settings)
                      _buildTopHeaderBar(),

                      const SizedBox(height: 2),

                      // 2. Main Game Viewport (Left Flight Graph + Right Dual Betting Panels)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Left Flight Graph Viewport
                              Expanded(
                                flex: 5,
                                child: _buildFlightGraphViewport(),
                              ),

                              const SizedBox(width: 8),

                              // Right Dual Betting Panel
                              Expanded(
                                flex: 4,
                                child: _buildRightBettingPanels(),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 2),

                      // 3. Recent Rounds History Bar (Bottom)
                      _buildRecentRoundsBar(),
                    ],
                  ),
                ),

                // Neutral Dark Overlay on Ad Launch (Prevents any red screen/flash!)
                if (_isAdLaunching)
                  Positioned.fill(
                    child: Container(
                      color: const Color(0xFF1B0E07),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: Color(0xFFFFD700),
                              strokeWidth: 3.0,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Loading Ad...',
                              style: TextStyle(
                                color: Color(0xFFFFFDD0),
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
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
    );
  }

  // 1. Top Header Bar (Fully Responsive Layout for Landscape Screen Widths)
  Widget _buildTopHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
          // Back Button
          InkWell(
            onTap: _handleExitGame,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFB8860B)],
                ),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF201008),
                size: 20,
              ),
            ),
          ),

          const Spacer(),

          // Aviator Logo Banner Image
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Image.asset(
                'assets/images/avitor game/Golden Aviator Crown Wing Emblem.png',
                height: 40,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Text(
                    'AVIATOR',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD700),
                    ),
                  );
                },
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
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF2C0A16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/avitor game/Glossy Gold Coin Stacks with Stars.png',
                    width: 20,
                    height: 20,
                  ),
                  const SizedBox(width: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${_session.coinBalance}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Image.asset(
                    'assets/images/avitor game/Glossy Green Plus Button with Gold Rim.png',
                    width: 18,
                    height: 18,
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
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/images/avitor game/Glossy Golden 3D Gear Icon.png',
              width: 34,
              height: 34,
            ),
          ),
        ],
      ),
    );
  }

  // 2. Left Flight Graph Viewport
  Widget _buildFlightGraphViewport() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1B072B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFD700),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.8),
            blurRadius: 8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          children: [
            // Cloudscape Background
            Positioned.fill(
              child: Image.asset(
                'assets/images/avitor game/Neon Magenta Cloudscape Background.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFF1F0C28),
                  );
                },
              ),
            ),

            // Top Header Ribbon: FLIGHT IN PROGRESS
            Positioned(
              top: 6,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E040E),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
                  ),
                  child: Text(
                    _gameState == AviatorState.flying
                        ? '>>>  FLIGHT IN PROGRESS  <<<'
                        : '>>>  WAITING FOR NEXT ROUND  <<<',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD700),
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ),

            // Y-Axis Multiplier Scale Marks on Left
            Positioned(
              left: 8,
              top: 30,
              bottom: 20,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('5.00x',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700))),
                  Text('4.00x',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700))),
                  Text('3.00x',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700))),
                  Text('2.00x',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700))),
                  Text('1.50x',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700))),
                  Text('1.00x',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700))),
                ],
              ),
            ),

            // Custom Painter Trajectory Curve & Animated Airplane
            if (_gameState == AviatorState.flying)
              Positioned.fill(
                child: CustomPaint(
                  painter: FlightTrajectoryPainter(
                    progress: _flightProgress.clamp(0.0, 1.0),
                    planeImage: _planeImage,
                  ),
                ),
              ),

            // Large Multiplier Text / Crashed Overlay in Center
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_gameState == AviatorState.flying) ...[
                    Text(
                      '${_currentMultiplier.toStringAsFixed(2)}x',
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF00E676),
                        letterSpacing: 2.0,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            offset: Offset(2, 2),
                            blurRadius: 8,
                          ),
                          Shadow(
                            color: Color(0xFF00E676),
                            blurRadius: 15,
                          ),
                        ],
                      ),
                    ),
                  ] else if (_gameState == AviatorState.crashed) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4A1010).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.redAccent, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.redAccent.withValues(alpha: 0.6),
                            blurRadius: 20,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            '💥 FLEW AWAY!',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.redAccent,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_crashTargetMultiplier.toStringAsFixed(2)}x',
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: Colors.redAccent,
                              letterSpacing: 1.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Text(
                      '1.00x',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD700),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bottom Left Corner Free Bets Counter Badge
            Positioned(
              left: 10,
              bottom: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF38081C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFFFD700),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Text(
                  'FREE BETS : $_freeBetsRemaining/3',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFFDD0),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Right Dual Betting Panels (Fully Responsive for Landscape Screen Heights & Widths)
  Widget _buildRightBettingPanels() {
    return Column(
      children: [
        // Row 1: BET 1 & BET 2 Panels Side-by-Side
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _buildSingleBetPanel(
                  panelTitle: 'BET 1',
                  amount: _bet1Amount,
                  isBetSelected: _bet1Selected,
                  isCashedOut: _bet1CashedOut,
                  cashOutMultiplier: _bet1CashOutMultiplier,
                  cashOutWinCoins: _bet1WinCoins,
                  onDecrease: () => _adjustBet1(-10),
                  onIncrease: () => _adjustBet1(10),
                  onCashOut: _cashOutBet1,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildSingleBetPanel(
                  panelTitle: 'BET 2',
                  amount: _bet2Amount,
                  isBetSelected: _bet2Selected,
                  isCashedOut: _bet2CashedOut,
                  cashOutMultiplier: _bet2CashOutMultiplier,
                  cashOutWinCoins: _bet2WinCoins,
                  onDecrease: () => _adjustBet2(-10),
                  onIncrease: () => _adjustBet2(10),
                  onCashOut: _cashOutBet2,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 6),

        // Row 2: Checkboxes Selector Container ([✓] BET 1 100   [ ] BET 2 500)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF100502),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Checkbox 1
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: InkWell(
                    onTap: _toggleBet1Selection,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _bet1Selected
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          color: const Color(0xFF00E676),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'BET 1',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFFDD0),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Image.asset(
                          'assets/images/avitor game/Glossy Gold Coin Stacks with Stars.png',
                          width: 14,
                          height: 14,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '$_bet1Amount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFFD700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 6),

              // Checkbox 2
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: InkWell(
                    onTap: _toggleBet2Selection,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _bet2Selected
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          color: const Color(0xFF00E676),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'BET 2',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFFDD0),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Image.asset(
                          'assets/images/avitor game/Glossy Gold Coin Stacks with Stars.png',
                          width: 14,
                          height: 14,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '$_bet2Amount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFFD700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 6),

        // Row 3: Master Control Buttons: Golden PLACE BET & EXTRA BET WATCH AD Button
        Row(
          children: [
            Expanded(
              flex: 3,
              child: ScaleTransition(
                scale: _placeBetPulseAnimation,
                child: InkWell(
                  onTap: _gameState == AviatorState.flying
                      ? null
                      : _handleMasterPlaceBet,
                  child: Image.asset(
                    'assets/images/avitor game/Glossy Golden Place Bet Button.png',
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 2,
              child: ScaleTransition(
                scale: _extraBetPulseAnimation,
                child: InkWell(
                  onTap: _handleExtraBetAd,
                  child: Image.asset(
                    'assets/images/avitor game/Extra Bet Watch Ad Button.png',
                    height: 40,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/images/avitor game/Glossy Purple Play Again Button.png',
                        height: 40,
                        fit: BoxFit.contain,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSingleBetPanel({
    required String panelTitle,
    required int amount,
    required bool isBetSelected,
    required bool isCashedOut,
    required double cashOutMultiplier,
    required int cashOutWinCoins,
    required VoidCallback onDecrease,
    required VoidCallback onIncrease,
    required VoidCallback onCashOut,
  }) {
    final livePotentialWin = (amount * _currentMultiplier).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E0E07).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Header Title Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF38081C),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              panelTitle,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFD700),
              ),
            ),
          ),

          // Bet Amount Adjuster (- 🪙 100 +)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InkWell(
                  onTap: onDecrease,
                  child: Image.asset(
                    'assets/images/avitor game/Glossy Purple Minus Button.png',
                    width: 20,
                    height: 20,
                  ),
                ),
                const SizedBox(width: 4),
                Image.asset(
                  'assets/images/avitor game/Glossy Gold Coin Stacks with Stars.png',
                  width: 14,
                  height: 14,
                ),
                const SizedBox(width: 2),
                Text(
                  '$amount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFFDD0),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: onIncrease,
                  child: Image.asset(
                    'assets/images/avitor game/Glossy Gold-Edged Purple Plus Button.png',
                    width: 20,
                    height: 20,
                  ),
                ),
              ],
            ),
          ),

          // Action Button (BET or CASH OUT Button)
          if (_gameState == AviatorState.flying && isBetSelected && !isCashedOut) ...[
            InkWell(
              onTap: onCashOut,
              child: SizedBox(
                height: 38,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                      'assets/images/avitor game/cash out.png',
                      height: 38,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          'assets/images/avitor game/Glossy Red Cash Out Button.png',
                          height: 38,
                          fit: BoxFit.contain,
                        );
                      },
                    ),
                    Positioned(
                      bottom: 3,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/avitor game/Glossy Gold Coin Stacks with Stars.png',
                            width: 12,
                            height: 12,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$livePotentialWin COINS',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFD700),
                              letterSpacing: 0.5,
                              shadows: [
                                Shadow(
                                  color: Colors.black,
                                  offset: Offset(1, 1),
                                  blurRadius: 3,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (isCashedOut) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E381E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF00E676), width: 1.5),
              ),
              child: Text(
                '+$cashOutWinCoins',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00E676),
                ),
              ),
            ),
          ] else ...[
            Image.asset(
              'assets/images/avitor game/Glossy Green BET Button.png',
              height: 36,
              fit: BoxFit.contain,
            ),
          ],
        ],
      ),
    );
  }

  // 4. Recent Rounds History Bar (Bottom)
  Widget _buildRecentRoundsBar() {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          const Icon(
            Icons.history_rounded,
            color: Color(0xFFFFD700),
            size: 16,
          ),
          const SizedBox(width: 4),
          const Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'RECENT ROUNDS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD700),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _recentMultipliers.length,
              itemBuilder: (context, index) {
                final mult = _recentMultipliers[index];
                Color badgeColor = const Color(0xFF00E676);
                if (mult >= 3.0) {
                  badgeColor = const Color(0xFFA000FF);
                } else if (mult < 1.5) {
                  badgeColor = const Color(0xFFFF5252);
                }

                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E0E07),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: badgeColor, width: 1.2),
                  ),
                  child: Text(
                    '${mult.toStringAsFixed(2)}x',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: badgeColor,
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
}

// Custom Painter for Flight Trajectory Glowing Curve & Animated Airplane
class FlightTrajectoryPainter extends CustomPainter {
  final double progress;
  final ui.Image? planeImage;

  FlightTrajectoryPainter({
    required this.progress,
    required this.planeImage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    final double normX = progress.clamp(0.0, 0.85);
    final double normY = sin(normX * pi / 2);

    final double endX = size.width * normX;
    final double endY = size.height * (1.0 - normY * 0.75);

    // 1. Red Filled Gradient Area under Curve
    final Path areaPath = Path();
    areaPath.moveTo(0, size.height);
    areaPath.lineTo(0, size.height * 0.9);
    areaPath.quadraticBezierTo(
      size.width * normX * 0.5,
      size.height * 0.9,
      endX,
      endY,
    );
    areaPath.lineTo(endX, size.height);
    areaPath.close();

    final Paint fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFF1744).withValues(alpha: 0.5),
          const Color(0xFFFF1744).withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(areaPath, fillPaint);

    // 2. Glowing Red Trajectory Line
    final Path linePath = Path();
    linePath.moveTo(0, size.height * 0.9);
    linePath.quadraticBezierTo(
      size.width * normX * 0.5,
      size.height * 0.9,
      endX,
      endY,
    );

    final glowPaint = Paint()
      ..color = const Color(0xFFFF1744).withValues(alpha: 0.85)
      ..strokeWidth = 5.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4.0);

    final linePaint = Paint()
      ..color = const Color(0xFFFFFDD0)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, glowPaint);
    canvas.drawPath(linePath, linePaint);

    // 3. White Spark Dots along Trail
    final sparkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (double i = 0.2; i <= normX; i += 0.15) {
      final double dotY = sin(i * pi / 2);
      final double dotX = size.width * i;
      final double dotYPos = size.height * (1.0 - dotY * 0.75);
      canvas.drawCircle(Offset(dotX, dotYPos), 3.0, sparkPaint);
    }

    // 4. Draw Airplane directly at exact endX, endY ahead of the curve!
    if (planeImage != null) {
      final double dx = size.width * 0.85;
      final double dy =
          -size.height * 0.75 * (pi / 2) * cos(normX * pi / 2);
      final double angle = atan2(dy, dx);

      canvas.save();
      canvas.translate(endX, endY);
      canvas.rotate(angle);

      const double planeSize = 54.0;
      final Rect dstRect = Rect.fromLTWH(
        -planeSize / 2,
        -planeSize / 2,
        planeSize,
        planeSize,
      );
      final Rect srcRect = Rect.fromLTWH(
        0,
        0,
        planeImage!.width.toDouble(),
        planeImage!.height.toDouble(),
      );

      canvas.drawImageRect(planeImage!, srcRect, dstRect, Paint());
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant FlightTrajectoryPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.planeImage != planeImage;
  }
}
