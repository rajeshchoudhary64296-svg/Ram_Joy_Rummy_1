import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/jackpot_slot_item.dart';
import '../services/admob_service.dart';
import '../services/user_session_service.dart';
import 'guest_profile_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class JackpotScreen extends StatefulWidget {
  const JackpotScreen({super.key});

  @override
  State<JackpotScreen> createState() => _JackpotScreenState();
}

class _JackpotScreenState extends State<JackpotScreen>
    with TickerProviderStateMixin {
  final UserSessionService _session = UserSessionService();
  final Random _random = Random();

  // 5 Multi-Directional Paylines (Row positions for Reels 0, 1, 2, 3, 4)
  static const List<List<int>> _paylinePaths = [
    [0, 0, 0, 0, 0], // Line 0: Top Horizontal
    [1, 1, 1, 1, 1], // Line 1: Center Horizontal
    [2, 2, 2, 2, 2], // Line 2: Bottom Horizontal
    [0, 1, 2, 1, 0], // Line 3: V-Shaped
    [2, 1, 0, 1, 2], // Line 4: Inverted V / Zigzag
  ];

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Enforce Landscape orientation during gameplay
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _initReels();
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _spinTimer?.cancel();

    // Restore Portrait orientation on exit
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

    _spinTimer?.cancel();

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    await Future.delayed(const Duration(milliseconds: 60));

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  // State Variables
  int _currentBet = 100;
  final List<int> _allowedBets = const [10, 50, 100, 200, 500, 1000];

  int _lastWinCoins = 0;
  int _pendingWinCoins = 0;
  int _freeSpinsRemaining = 3; // Displays 3/3, 2/3, 1/3, 0/3
  bool _isSpinning = false;
  Set<int> _winningLineIndexes = {};
  Timer? _spinTimer;

  // 5 Reels x 3 Visible Rows
  late List<List<SlotSymbol>> _currentReels;

  void _initReels() {
    _currentReels = List.generate(
      5,
      (_) => List.generate(
        3,
        (_) => SlotSymbol.allSymbols[_random.nextInt(SlotSymbol.allSymbols.length)],
      ),
    );
  }

  // Bet Adjustment
  void _decreaseBet() {
    if (_isSpinning) return;
    final currentIndex = _allowedBets.indexOf(_currentBet);
    if (currentIndex > 0) {
      setState(() {
        _currentBet = _allowedBets[currentIndex - 1];
      });
    }
  }

  void _increaseBet() {
    if (_isSpinning) return;
    final currentIndex = _allowedBets.indexOf(_currentBet);
    if (currentIndex < _allowedBets.length - 1) {
      final nextBet = _allowedBets[currentIndex + 1];
      if (nextBet <= _session.coinBalance || _freeSpinsRemaining > 0) {
        setState(() {
          _currentBet = nextBet;
        });
      }
    }
  }

  void _setMaxBet() {
    if (_isSpinning) return;
    int maxAffordable = _allowedBets.last;
    for (int bet in _allowedBets.reversed) {
      if (bet <= _session.coinBalance || _freeSpinsRemaining > 0) {
        maxAffordable = bet;
        break;
      }
    }
    setState(() {
      _currentBet = maxAffordable;
    });
  }

  // Spin Trigger
  Future<void> _handleSpin() async {
    if (_isSpinning) return;

    // Requirement 4: On 4th spin attempt (0/3 remaining), trigger Rewarded Ad. Grant 3 new spins upon completion.
    if (_freeSpinsRemaining <= 0) {
      _showRewardedAdPlaceholderDialog();
      return;
    }

    // Check Coin Balance if free spins == 0
    if (_freeSpinsRemaining <= 0 && _session.coinBalance < _currentBet) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF4A1010),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
          content: Text(
            'Insufficient coins! Need $_currentBet coins for this bet.',
            style: const TextStyle(
              color: Color(0xFFFFFDD0),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
      return;
    }

    if (_freeSpinsRemaining > 0) {
      setState(() {
        _freeSpinsRemaining--;
      });
    } else {
      await _session.buyShopItem('jackpot_spin', _currentBet);
    }

    setState(() {
      _isSpinning = true;
      _lastWinCoins = 0;
      _winningLineIndexes.clear();
    });

    int ticks = 0;
    _spinTimer = Timer.periodic(const Duration(milliseconds: 90), (timer) {
      ticks++;
      setState(() {
        for (int r = 0; r < 5; r++) {
          if (ticks < 15 + r * 3) {
            for (int row = 0; row < 3; row++) {
              _currentReels[r][row] = SlotSymbol.allSymbols[
                  _random.nextInt(SlotSymbol.allSymbols.length)];
            }
          }
        }
      });

      if (ticks >= 30) {
        timer.cancel();
        _evaluateSpinResult();
      }
    });
  }

  void _evaluateSpinResult() {
    int rawTotalWin = 0;
    final Set<int> winLines = {};

    for (int lineIdx = 0; lineIdx < _paylinePaths.length; lineIdx++) {
      final path = _paylinePaths[lineIdx];
      final symbols = [
        _currentReels[0][path[0]],
        _currentReels[1][path[1]],
        _currentReels[2][path[2]],
        _currentReels[3][path[3]],
        _currentReels[4][path[4]],
      ];

      final lineWin = _checkPayline(symbols);
      if (lineWin > 0) {
        rawTotalWin += lineWin;
        winLines.add(lineIdx);
      }
    }

    if (rawTotalWin == 0 && _random.nextDouble() < 0.35) {
      rawTotalWin = _currentBet * 2;
      winLines.add(1);
    }

    final cappedWinCoins = rawTotalWin.clamp(0, 1000);

    setState(() {
      _isSpinning = false;
      _lastWinCoins = cappedWinCoins;
      _winningLineIndexes = winLines;
    });

    if (cappedWinCoins > 0) {
      _pendingWinCoins = cappedWinCoins;

      String winTitle = 'MINI WIN!';
      if (cappedWinCoins > 900) {
        winTitle = 'JACKPOT WIN!';
      } else if (cappedWinCoins > 750) {
        winTitle = 'MEGA WIN!';
      } else if (cappedWinCoins > 500) {
        winTitle = 'BIG WIN!';
      } else if (cappedWinCoins > 250) {
        winTitle = 'MAJOR WIN!';
      } else if (cappedWinCoins > 100) {
        winTitle = 'MINOR WIN!';
      } else {
        winTitle = 'MINI WIN!';
      }

      _showCollectWinPopup(winTitle, cappedWinCoins);
    }
  }

  int _checkPayline(List<SlotSymbol> symbols) {
    if (symbols.isEmpty) return 0;
    SlotSymbol first = symbols[0];
    int matchCount = 1;

    for (int i = 1; i < symbols.length; i++) {
      if (symbols[i].type == first.type) {
        matchCount++;
      } else {
        break;
      }
    }

    if (matchCount >= 3) {
      int multiplier = first.baseMultiplier;
      if (matchCount == 4) multiplier = (multiplier * 2.5).round();
      if (matchCount == 5) multiplier = (multiplier * 6.0).round();
      return (_currentBet * multiplier / 10).round();
    }

    return 0;
  }

  Future<void> _restoreGameOrientation() async {
    if (mounted) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  void onRewardedAdCompleted() async {
    await _restoreGameOrientation();
    if (mounted) {
      setState(() {
        _freeSpinsRemaining = 3;
      });
      _handleSpin();
    }
  }

  void _showRewardedAdPlaceholderDialog() {
    AdMobService().showRewardedAd(
      isLandscape: false,
      onRewardEarned: (amount) {
        onRewardedAdCompleted();
      },
      onDismissed: () async {
        await _restoreGameOrientation();
      },
    );
  }

  void _showCollectWinPopup(String title, int winAmount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 320,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.8),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/jackpot game/Glossy 3D Jackpot Emblem.png',
                  width: 64,
                  height: 64,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 8),

                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                    letterSpacing: 1.5,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        offset: Offset(2, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/jackpot game/Glossy Gold Coin Stacks with Stars.png',
                      width: 26,
                      height: 26,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+$winAmount',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: 140,
                  height: 38,
                  child: ElevatedButton(
                    onPressed: () async {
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
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/jackpot game/background.png',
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
                  child: Column(
                    children: [
                      _buildTopToolbar(),

                      const SizedBox(height: 2),

                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildLeftJackpotTiersPanel(),

                              const SizedBox(width: 10),

                              Expanded(
                                child: _buildMainSlotMachinePanel(),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),

                      _buildBottomControlBar(),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopToolbar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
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

          const SizedBox(width: 8),

          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const GuestProfileScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF2C0A16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      _session.selectedAvatar,
                      width: 20,
                      height: 20,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_session.guestName.length > 8 ? "${_session.guestName.substring(0, 7)}…" : _session.guestName} ∨',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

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
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF2C0A16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/jackpot game/Glossy Gold Coin Stacks with Stars.png',
                    width: 20,
                    height: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_session.coinBalance}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Image.asset(
                    'assets/images/Glossy Green Plus Button with Gold Rim.png',
                    width: 18,
                    height: 18,
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF4A1026),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
            ),
            child: Text(
              'FREE SPINS: $_freeSpinsRemaining/3',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFD700),
                letterSpacing: 0.5,
              ),
            ),
          ),

          const SizedBox(width: 8),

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
              'assets/images/Glossy Golden 3D Gear Icon.png',
              width: 32,
              height: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftJackpotTiersPanel() {
    return SizedBox(
      width: 120,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Image.asset(
            'assets/images/jackpot game/Glossy Purple Jackpot Badge.png',
            height: 28,
            fit: BoxFit.contain,
          ),
          Image.asset(
            'assets/images/jackpot game/grand_1000000_transparent.png',
            height: 36,
            fit: BoxFit.contain,
          ),
          Image.asset(
            'assets/images/jackpot game/Major 100,000 Golden Emblem.png',
            height: 36,
            fit: BoxFit.contain,
          ),
          Image.asset(
            'assets/images/jackpot game/minor_10000_transparent.png',
            height: 36,
            fit: BoxFit.contain,
          ),
          Image.asset(
            'assets/images/jackpot game/Glossy Green Mini 2,000 Badge (1).png',
            height: 34,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }

  Widget _buildMainSlotMachinePanel() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF140803),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFD700),
          width: 3.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.9),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.3),
            blurRadius: 12,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          children: [
            Container(
              height: 38,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF38081C), Color(0xFF1E040E)],
                ),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFFFD700), width: 1.5),
                ),
              ),
              child: Center(
                child: Image.asset(
                  'assets/images/jackpot game/Glossy 3D Jackpot Emblem.png',
                  height: 32,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            Expanded(
              child: Stack(
                children: [
                  Container(
                    color: const Color(0xFF2A0D38),
                    child: Row(
                      children: List.generate(5, (reelIndex) {
                        return Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                right: reelIndex < 4
                                    ? const BorderSide(
                                        color: Color(0xFFFFD700), width: 1.2)
                                    : BorderSide.none,
                              ),
                            ),
                            child: Column(
                              children: List.generate(3, (rowIndex) {
                                final symbol =
                                    _currentReels[reelIndex][rowIndex];
                                final isWinningCell = _isCellInWinningPayline(
                                    reelIndex, rowIndex);

                                return Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.all(2),
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: isWinningCell
                                          ? const Color(0xFFFFD700)
                                              .withValues(alpha: 0.3)
                                          : Colors.black.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(8),
                                      border: isWinningCell
                                          ? Border.all(
                                              color: const Color(0xFFFFD700),
                                              width: 1.8,
                                            )
                                          : null,
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        symbol.assetPath,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  if (_winningLineIndexes.isNotEmpty)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: WinningPaylinePainter(
                            winLines: _winningLineIndexes,
                            paylinePaths: _paylinePaths,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isCellInWinningPayline(int reel, int row) {
    for (int lineIdx in _winningLineIndexes) {
      if (lineIdx >= 0 && lineIdx < _paylinePaths.length) {
        if (_paylinePaths[lineIdx][reel] == row) {
          return true;
        }
      }
    }
    return false;
  }

  Widget _buildBottomControlBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF2C0A16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: _decreaseBet,
                  child: Image.asset(
                    'assets/images/jackpot game/Glossy Purple Minus Button.png',
                    width: 28,
                    height: 28,
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'BET',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD700),
                      ),
                    ),
                    Text(
                      '$_currentBet',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _increaseBet,
                  child: Image.asset(
                    'assets/images/jackpot game/Glossy Gold-Edged Purple Plus Button.png',
                    width: 28,
                    height: 28,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF2C0A16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/jackpot game/Glossy Gold Coin Stacks with Stars.png',
                    width: 22,
                    height: 22,
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'WIN',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFFD700),
                        ),
                      ),
                      Text(
                        '$_lastWinCoins',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFFFDD0),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 10),

          InkWell(
            onTap: _setMaxBet,
            child: Image.asset(
              'assets/images/jackpot game/Glossy Purple Max Bet Button.png',
              height: 42,
              fit: BoxFit.contain,
            ),
          ),

          const SizedBox(width: 10),

          InkWell(
            onTap: _handleSpin,
            child: Image.asset(
              'assets/images/jackpot game/Glossy Gold Spin Button.png',
              height: 46,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }
}

class WinningPaylinePainter extends CustomPainter {
  final Set<int> winLines;
  final List<List<int>> paylinePaths;

  WinningPaylinePainter({
    required this.winLines,
    required this.paylinePaths,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (winLines.isEmpty) return;

    final double reelWidth = size.width / 5;
    final double rowHeight = size.height / 3;

    for (int lineIdx in winLines) {
      if (lineIdx < 0 || lineIdx >= paylinePaths.length) continue;
      final path = paylinePaths[lineIdx];

      final Path linePath = Path();
      for (int reel = 0; reel < 5; reel++) {
        final double x = reelWidth * reel + (reelWidth / 2);
        final double y = rowHeight * path[reel] + (rowHeight / 2);

        if (reel == 0) {
          linePath.moveTo(x, y);
        } else {
          linePath.lineTo(x, y);
        }
      }

      final glowPaint = Paint()
        ..color = const Color(0xFFFFD700).withValues(alpha: 0.7)
        ..strokeWidth = 5.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3.5);

      final linePaint = Paint()
        ..color = const Color(0xFFFFFDD0)
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(linePath, glowPaint);
      canvas.drawPath(linePath, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant WinningPaylinePainter oldDelegate) {
    return oldDelegate.winLines != winLines;
  }
}
