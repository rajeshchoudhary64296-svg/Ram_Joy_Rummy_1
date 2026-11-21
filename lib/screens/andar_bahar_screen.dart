import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/user_session_service.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

enum AndarBaharState {
  betting,
  dealing,
  result,
}

enum BetSide {
  andar,
  bahar,
}

class PlayingCard {
  final String suit; // '♥', '♦', '♣', '♠'
  final String rank; // 'A', '2'-'10', 'J', 'Q', 'K'
  final Color color;

  const PlayingCard({
    required this.suit,
    required this.rank,
    required this.color,
  });

  @override
  String toString() => '$rank$suit';
}

class AndarBaharScreen extends StatefulWidget {
  const AndarBaharScreen({super.key});

  @override
  State<AndarBaharScreen> createState() => _AndarBaharScreenState();
}

class _AndarBaharScreenState extends State<AndarBaharScreen>
    with TickerProviderStateMixin {
  final UserSessionService _session = UserSessionService();
  final Random _random = Random();

  late AnimationController _betPulseController;
  late Animation<double> _betPulseAnimation;

  late AnimationController _extraBetPulseController;
  late Animation<double> _extraBetPulseAnimation;

  // Deck & Card State
  List<PlayingCard> _deck = [];
  PlayingCard? _jokerCard;
  List<PlayingCard> _andarCards = [];
  List<PlayingCard> _baharCards = [];

  AndarBaharState _gameState = AndarBaharState.betting;
  BetSide? _winningSide;

  // Chip Denominations
  final List<int> _chipValues = const [10, 50, 100, 200, 500, 1000, 2000, 5000];
  int _selectedChipValue = 100;

  // Active Bets
  int _andarBetAmount = 0;
  int _baharBetAmount = 0;

  // Free Bets System
  int _freeBetsRemaining = 3;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Enforce Landscape orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Bet Button Pulse/Bounce Animation
    _betPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _betPulseAnimation = Tween<double>(begin: 0.96, end: 1.05).animate(
      CurvedAnimation(
        parent: _betPulseController,
        curve: Curves.easeInOut,
      ),
    );

    // Extra Bet Watch Ad Pulse/Bounce Animation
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

    _initializeNewRound();
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _betPulseController.dispose();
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

  // Generate standard 52-card deck
  List<PlayingCard> _generateDeck() {
    final List<PlayingCard> deck = [];
    const suits = ['♥', '♦', '♣', '♠'];
    const ranks = [
      'A',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '10',
      'J',
      'Q',
      'K'
    ];

    for (final suit in suits) {
      final color = (suit == '♥' || suit == '♦') ? Colors.red : Colors.black;
      for (final rank in ranks) {
        deck.add(PlayingCard(suit: suit, rank: rank, color: color));
      }
    }

    deck.shuffle(_random);
    return deck;
  }

  // Initialize New Game Round
  void _initializeNewRound() {
    _deck = _generateDeck();
    _jokerCard = _deck.removeAt(0);
    _andarCards = [];
    _baharCards = [];
    _andarBetAmount = 0;
    _baharBetAmount = 0;
    _winningSide = null;
    _gameState = AndarBaharState.betting;
  }

  // Place Chip on Side
  void _placeBetOnSide(BetSide side) {
    if (_gameState != AndarBaharState.betting) return;

    final int cost = _selectedChipValue;
    if (_session.coinBalance < cost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF4A1010),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
          content: Text(
            'Insufficient coins for $cost chip bet!',
            style: const TextStyle(color: Color(0xFFFFFDD0)),
          ),
        ),
      );
      return;
    }

    setState(() {
      if (side == BetSide.andar) {
        _andarBetAmount += cost;
      } else {
        _baharBetAmount += cost;
      }
    });
  }

  // Deal Cards Animation Sequence
  void _handleStartDeal() async {
    if (_gameState != AndarBaharState.betting) return;

    if (_andarBetAmount == 0 && _baharBetAmount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF2C190E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFFFD700), width: 1.5),
          ),
          content: const Text(
            'Place a bet on Andar or Bahar to deal!',
            style: TextStyle(color: Color(0xFFFFFDD0)),
          ),
        ),
      );
      return;
    }

    // Check Free Bets Cycle (4th attempt -> Direct Rewarded Ad)
    if (_freeBetsRemaining <= 0) {
      _triggerDirectRewardedAd();
      return;
    }

    // Deduct total bet cost and consume 1 free bet
    final int totalBetCost = _andarBetAmount + _baharBetAmount;
    await _session.buyShopItem('andar_bahar_bet', totalBetCost);

    setState(() {
      _freeBetsRemaining--;
      _gameState = AndarBaharState.dealing;
    });

    // Alternate dealing to Andar then Bahar until rank matches Joker
    BetSide turn = BetSide.andar;
    while (_deck.isNotEmpty) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      final card = _deck.removeAt(0);
      setState(() {
        if (turn == BetSide.andar) {
          _andarCards.insert(0, card);
        } else {
          _baharCards.insert(0, card);
        }
      });

      // Match found!
      if (card.rank == _jokerCard!.rank) {
        _winningSide = turn;
        break;
      }

      turn = turn == BetSide.andar ? BetSide.bahar : BetSide.andar;
    }

    // Calculate Payout
    int totalWinCoins = 0;
    if (_winningSide == BetSide.andar && _andarBetAmount > 0) {
      totalWinCoins = _andarBetAmount * 2;
    } else if (_winningSide == BetSide.bahar && _baharBetAmount > 0) {
      totalWinCoins = _baharBetAmount * 2;
    }

    if (totalWinCoins > 0) {
      await _session.addCoins(totalWinCoins);
    }

    setState(() {
      _gameState = AndarBaharState.result;
    });

    if (mounted) {
      _showWinResultPopup(_winningSide!, totalWinCoins);
    }
  }

  // Result Win Popup (Overflow Fix + Zero Ad Interruption on Coin Collect)
  void _showWinResultPopup(BetSide winningSide, int winCoins) {
    final String sideName = winningSide == BetSide.andar ? 'ANDAR' : 'BAHAR';
    final Color sideColor = winningSide == BetSide.andar
        ? const Color(0xFF29B6F6)
        : const Color(0xFFFF5252);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
          child: Container(
            width: 320,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/andar bhar game /Crowned Andar Bahar Casino Logo (1).png',
                    height: 44,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$sideName WINS!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: sideColor,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (winCoins > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/Glossy Gold Coin Stacks with Stars.png',
                          width: 26,
                          height: 26,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '+$winCoins Coins',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFFDD0),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const Text(
                      'Better Luck Next Round!',
                      style: TextStyle(color: Color(0xFFFFE082), fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 140,
                    height: 38,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        if (mounted) {
                          setState(() {
                            _initializeNewRound();
                          });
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
                        'PLAY AGAIN',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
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

  Future<void> _restoreGameOrientation() async {
    if (mounted) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  bool _isAdLaunching = false;

  // Extra Bet Watch Ad Action (1 Extra Bet Flow)
  void _handleExtraBetAd() {
    if (_isAdLaunching || _isLoadingAd) return;

    setState(() {
      _isAdLaunching = true;
      _isLoadingAd = true;
    });

    AdMobService().showRewardedAd(
      isLandscape: false,
      onRewardEarned: (amount) async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
            _isLoadingAd = false;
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
                '1 Extra Free Bet granted successfully! 🃏✨',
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
            _isLoadingAd = false;
          });
        }
      },
    );
  }

  bool _isLoadingAd = false;

  void _triggerDirectRewardedAd() {
    if (_isAdLaunching || _isLoadingAd) return;

    setState(() {
      _isAdLaunching = true;
      _isLoadingAd = true;
    });

    AdMobService().showRewardedAd(
      isLandscape: false,
      onRewardEarned: (amount) async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
            _isLoadingAd = false;
            _freeBetsRemaining = 3; // Reset counter to 3/3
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
                '3 New Free Spins Granted! 🃏✨',
                style: TextStyle(color: Color(0xFFFFFDD0)),
              ),
            ),
          );
          _handleStartDeal();
        }
      },
      onDismissed: () async {
        await _restoreGameOrientation();
        if (mounted) {
          setState(() {
            _isAdLaunching = false;
            _isLoadingAd = false;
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
                // Wood Texture Background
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
                  child: Column(
                    children: [
                      // 1. Top Header (Strict Requirement 2: Back, Coin Balance, Settings)
                      _buildTopHeaderBar(),

                      const SizedBox(height: 2),

                      // 2. Main Game Board
                      Expanded(
                        child: _buildGameBoard(),
                      ),

                      const SizedBox(height: 4),

                      // 3. Bottom Betting Chips & Controls Bar
                      _buildBottomControlBar(),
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

  // 1. Top Header Bar (Strict Requirement 2: Back, Coin Balance, Settings)
  Widget _buildTopHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          // Back Button
          InkWell(
            onTap: _handleExitGame,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 36,
              height: 36,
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
                size: 22,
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
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF2C0A16),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 22,
                    height: 22,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_session.coinBalance}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Image.asset(
                    'assets/images/andar bhar game /Glossy Green Plus Button with Gold Rim.png',
                    width: 20,
                    height: 20,
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

          // Free Bets Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF4A1026),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
            ),
            child: Text(
              'FREE BETS: $_freeBetsRemaining/3',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFD700),
              ),
            ),
          ),

          const SizedBox(width: 10),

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
              'assets/images/andar bhar game /Glossy Golden 3D Gear Icon.png',
              width: 36,
              height: 36,
            ),
          ),
        ],
      ),
    );
  }

  // 2. Main Game Board Table
  Widget _buildGameBoard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF230836), // Deep purple casino felt
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFFFD700), width: 3.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.8),
            blurRadius: 12,
          ),
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.3),
            blurRadius: 15,
          ),
        ],
      ),
      child: Stack(
        children: [
          // Logo Emblem at Top Center
          Positioned(
            top: 4,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                'assets/images/andar bhar game /Crowned Andar Bahar Casino Logo (1).png',
                height: 48,
                fit: BoxFit.contain,
              ),
            ),
          ),

          // Main Interactive Layout
          Positioned.fill(
            top: 52,
            bottom: 10,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  // ANDAR Betting Box (Blue)
                  Expanded(
                    flex: 4,
                    child: _buildBettingBox(
                      side: BetSide.andar,
                      title: 'Andar',
                      iconSymbol: '♠',
                      boxColor: const Color(0xFF0D47A1),
                      borderColor: const Color(0xFF29B6F6),
                      currentBetAmount: _andarBetAmount,
                      dealtCard: _andarCards.isNotEmpty ? _andarCards.first : null,
                    ),
                  ),

                  // Center Joker Card Slot
                  Expanded(
                    flex: 3,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'JOKER',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFD700),
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _buildPlayingCardWidget(_jokerCard, isJoker: true),
                      ],
                    ),
                  ),

                  // BAHAR Betting Box (Red)
                  Expanded(
                    flex: 4,
                    child: _buildBettingBox(
                      side: BetSide.bahar,
                      title: 'Bahar',
                      iconSymbol: '♥',
                      boxColor: const Color(0xFFB71C1C),
                      borderColor: const Color(0xFFFF5252),
                      currentBetAmount: _baharBetAmount,
                      dealtCard: _baharCards.isNotEmpty ? _baharCards.first : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Betting Box Component for Andar / Bahar
  Widget _buildBettingBox({
    required BetSide side,
    required String title,
    required String iconSymbol,
    required Color boxColor,
    required Color borderColor,
    required int currentBetAmount,
    required PlayingCard? dealtCard,
  }) {
    final bool isWinner = _winningSide == side;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _placeBetOnSide(side),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: boxColor.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isWinner ? const Color(0xFFFFD700) : borderColor,
              width: isWinner ? 3.5 : 2.0,
            ),
            boxShadow: [
              if (isWinner)
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Title Row (e.g. ♠ Andar)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    iconSymbol,
                    style: TextStyle(
                      fontSize: 16,
                      color: borderColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),

              // Dealt Card Face or Chip Stack Graphic
              if (dealtCard != null) ...[
                _buildPlayingCardWidget(dealtCard),
              ] else ...[
                Image.asset(
                  'assets/images/Glossy Gold Coin Stacks with Stars.png',
                  height: 38,
                  fit: BoxFit.contain,
                ),
              ],

              // Bet Amount Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
                ),
                child: Text(
                  'BET: $currentBetAmount',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Realistic Playing Card Face Widget
  Widget _buildPlayingCardWidget(PlayingCard? card, {bool isJoker = false}) {
    if (card == null) {
      return Container(
        width: 48,
        height: 68,
        decoration: BoxDecoration(
          color: const Color(0xFF32104A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
        ),
        child: const Center(
          child: Icon(Icons.style, color: Color(0xFFFFD700), size: 22),
        ),
      );
    }

    return Container(
      width: 48,
      height: 68,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isJoker ? const Color(0xFFFFD700) : Colors.grey.shade400,
          width: isJoker ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
          if (isJoker)
            BoxShadow(
              color: const Color(0xFFFFD700).withValues(alpha: 0.5),
              blurRadius: 10,
            ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                card.rank,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: card.color,
                ),
              ),
            ),
            Text(
              card.suit,
              style: TextStyle(
                fontSize: 18,
                color: card.color,
              ),
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                card.rank,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: card.color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Bottom Betting Chips & Controls Bar (Strict Requirement 5 & 6)
  Widget _buildBottomControlBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
          // Extra Bet Watch Ad Button (Replaces Clear button per Requirement 6)
          ScaleTransition(
            scale: _extraBetPulseAnimation,
            child: InkWell(
              onTap: _handleExtraBetAd,
              child: Image.asset(
                'assets/images/andar bhar game /Extra Bet Watch Ad Button.png',
                height: 38,
                fit: BoxFit.contain,
              ),
            ),
          ),

          const Spacer(),

          // Chips Selector Row
          ...List.generate(_chipValues.length, (index) {
            final value = _chipValues[index];
            final bool isSelected = _selectedChipValue == value;

            String assetName;
            switch (value) {
              case 10:
                assetName = 'Glossy Green Casino Chip with 10.png';
                break;
              case 50:
                assetName = 'Glossy Blue Casino Chip 50.png';
                break;
              case 100:
                assetName = 'Glossy Purple 100 Poker Chip.png';
                break;
              case 200:
                assetName = 'Glossy Red 200 Casino Chip.png';
                break;
              case 500:
                assetName = 'Glossy Golden 500 Casino Chip.png';
                break;
              case 1000:
                assetName = 'Glossy Purple 1K Poker Chip Badge.png';
                break;
              case 2000:
                assetName = 'Glossy Blue 2K Poker Chip.png';
                break;
              case 5000:
                assetName = 'Glossy Gold 5K Casino Chip (1).png';
                break;
              default:
                assetName = 'Glossy Green Casino Chip with 10.png';
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedChipValue = value;
                  });
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.8),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/andar bhar game /$assetName',
                    width: isSelected ? 36 : 32,
                    height: isSelected ? 36 : 32,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            );
          }),

          const Spacer(),

          // Main Glossy Green BET Button with Pulse Animation
          ScaleTransition(
            scale: _betPulseAnimation,
            child: InkWell(
              onTap: _gameState == AndarBaharState.dealing
                  ? null
                  : _handleStartDeal,
              child: Image.asset(
                'assets/images/andar bhar game /Glossy Green BET Button.png',
                height: 38,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
