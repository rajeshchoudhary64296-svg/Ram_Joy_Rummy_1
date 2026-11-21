import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/user_session_service.dart';
import 'andar_bahar_screen.dart';
import 'aviator_screen.dart';
import 'color_block_screen.dart';
import 'jackpot_screen.dart';
import 'math_quiz_screen.dart';
import 'scratch_card_screen.dart';
import 'shop_screen.dart';
import 'spin_wheel_screen.dart';

class GameZoneItem {
  final String title;
  final String description;
  final String assetPath;
  final Color accentColor;
  final Widget targetScreen;
  final int bonusReward;

  const GameZoneItem({
    required this.title,
    required this.description,
    required this.assetPath,
    required this.accentColor,
    required this.targetScreen,
    required this.bonusReward,
  });
}

class GameZoneScreen extends StatefulWidget {
  const GameZoneScreen({super.key});

  @override
  State<GameZoneScreen> createState() => _GameZoneScreenState();
}

class _GameZoneScreenState extends State<GameZoneScreen> {
  final UserSessionService _session = UserSessionService();
  bool _isProcessingAd = false;

  final List<GameZoneItem> _games = const [
    GameZoneItem(
      title: '777 Jackpot Slot',
      description: 'Spin reels & win massive golden jackpots!',
      assetPath: 'assets/images/Gilded 777 Jackpot Casino Banner.png',
      accentColor: Color(0xFFFFD700),
      targetScreen: JackpotScreen(),
      bonusReward: 200,
    ),
    GameZoneItem(
      title: 'Lucky Spin Wheel',
      description: 'Spin the wheel for daily prizes & coins!',
      assetPath: 'assets/images/Spin Wheel Game Banner.png',
      accentColor: Color(0xFFD500F9),
      targetScreen: SpinWheelScreen(),
      bonusReward: 150,
    ),
    GameZoneItem(
      title: 'Math Quiz & Puzzle',
      description: 'Solve fun math questions & earn smart rewards.',
      assetPath: 'assets/images/3D Math Quiz with Books and Lightbulb.png',
      accentColor: Color(0xFF00E5FF),
      targetScreen: MathQuizScreen(),
      bonusReward: 100,
    ),
    GameZoneItem(
      title: 'Aviator x10 Gold',
      description: 'Cash out before the plane flies away!',
      assetPath: 'assets/images/Aviator x10 Gold Airframe.png',
      accentColor: Color(0xFF00E676),
      targetScreen: AviatorScreen(),
      bonusReward: 250,
    ),
    GameZoneItem(
      title: 'Andar Bahar Casino',
      description: 'Classic Indian card betting game of chance.',
      assetPath: 'assets/images/Glossy Andar Bahar Casino Banner.png',
      accentColor: Color(0xFF2979FF),
      targetScreen: AndarBaharScreen(),
      bonusReward: 200,
    ),
    GameZoneItem(
      title: 'Color Block Puzzle',
      description: 'Drag & place blocks, clear rows and score high!',
      assetPath: 'assets/images/Color Block Game Logo.png',
      accentColor: Color(0xFF00E676),
      targetScreen: ColorBlockScreen(),
      bonusReward: 150,
    ),
    GameZoneItem(
      title: 'Scratch Card Win',
      description: 'Scratch metallic cards & win up to 500 coins!',
      assetPath: 'assets/images/Glossy Purple Scratch Card Game.png',
      accentColor: Color(0xFFD500F9),
      targetScreen: ScratchCardScreen(),
      bonusReward: 200,
    ),
  ];

  bool _hasTriggeredGameZoneAd = false;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Placement 2: Game Zone Entry App Open Ad (Triggers AFTER Game Zone Screen is rendered)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasTriggeredGameZoneAd) {
        _hasTriggeredGameZoneAd = true;
        AdMobService().showAppOpenAdForPlacement('Game Zone Entry');
      }
    });
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    super.dispose();
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  bool _isNavigatingToGame = false;

  void _onPlayGameTap(GameZoneItem game) {
    if (_isNavigatingToGame) return;
    _isNavigatingToGame = true;

    HapticFeedback.selectionClick();

    // Interstitial Ads triggered when opening these 3 games: Math Quiz, Aviator (landscape), Color Block.
    // Scratch Card opens directly without Interstitial Ads.
    final bool isSelectedForInterstitial =
        game.title.contains('Math Quiz') ||
        game.title.contains('Aviator') ||
        game.title.contains('Color Block');

    void launchGameScreen() {
      if (!mounted) return;
      _isNavigatingToGame = false;
      final bool isLandscapeGame = game.title.contains('Aviator') ||
          game.title.contains('Jackpot') ||
          game.title.contains('Andar Bahar');

      if (isLandscapeGame) {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => game.targetScreen,
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 150),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => game.targetScreen),
        );
      }
    }

    if (isSelectedForInterstitial) {
      AdMobService().showInterstitialAd(
        onDismissed: launchGameScreen,
        isLandscape: false,
      );
    } else {
      launchGameScreen();
    }
  }

  // AD + 2x Reward Flow
  void _showAdAndGiveDoubleReward(GameZoneItem game) {
    if (_isProcessingAd) return;

    setState(() {
      _isProcessingAd = true;
    });

    HapticFeedback.lightImpact();

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) async {
        final int doubleReward = game.bonusReward * 2;
        await _session.addCoins(doubleReward);

        HapticFeedback.heavyImpact();

        if (mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                backgroundColor: const Color(0xFF0B2416),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: const BorderSide(color: Color(0xFF00E676), width: 2.5),
                ),
                title: const Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded,
                        color: Color(0xFFFFD700), size: 28),
                    SizedBox(width: 8),
                    Text(
                      'AD 2× REWARD!',
                      style: TextStyle(
                        color: Color(0xFFFFD700),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                content: Text(
                  'Successfully completed Rewarded Ad!\n+$doubleReward 2× Bonus Coins credited to your wallet for ${game.title}. 🪙✨',
                  style: const TextStyle(color: Color(0xFFFFFDD0), fontSize: 13),
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E676),
                      foregroundColor: const Color(0xFF040E0A),
                    ),
                    child: const Text('AWESOME',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ],
              );
            },
          );
        }
      },
      onDismissed: () {
        if (mounted) {
          setState(() {
            _isProcessingAd = false;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        children: [
          // Background Gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Color(0xFF1B2C4B),
                    Color(0xFF0A0E1A),
                    Color(0xFF05070E),
                  ],
                  center: Alignment.topCenter,
                  radius: 1.3,
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top Header Bar
                _buildHeaderBar(),

                const SizedBox(height: 6),

                // Game Zone List with Native Advanced Test Ad at Bottom
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    itemCount: _games.length + 1,
                    itemBuilder: (context, index) {
                      if (index < _games.length) {
                        return _buildGameCard(_games[index]);
                      } else {
                        // Native Advanced Test Ad at the bottom of the games list
                        return const Padding(
                          padding: EdgeInsets.only(top: 4, bottom: 20),
                          child: AdMobNativeWidget(height: 110),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Header Bar
  Widget _buildHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Back Button
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFB8860B)],
                ),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF1A0E07),
                size: 24,
              ),
            ),
          ),

          const Spacer(),

          // Title
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'GAME ZONE',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD700),
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                'ALL CASINO GAMES PLAYABLE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00E5FF),
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Coin Balance Pill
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
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF142036),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFD700), width: 2.0),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 24,
                    height: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_session.coinBalance}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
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

  // Premium Game Card UI
  Widget _buildGameCard(GameZoneItem game) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF142036),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: game.accentColor.withValues(alpha: 0.7),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: game.accentColor.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left side: Game Icon / Artwork Box
              Container(
                width: 68,
                height: 68,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A0E1A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: game.accentColor,
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    game.assetPath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.sports_esports_rounded,
                        color: game.accentColor,
                        size: 36,
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // Right side: Game Name & Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            game.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: game.accentColor,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E676).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFF00E676), width: 1.0),
                          ),
                          child: const Text(
                            'PLAYABLE',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF00E676),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      game.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFC5CEE0),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Bottom Row: PLAY and AD + 2× Buttons
          Row(
            children: [
              // PLAY Button
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _onPlayGameTap(game),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: game.accentColor,
                    foregroundColor: const Color(0xFF0A0E1A),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 6,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 20),
                      SizedBox(width: 4),
                      Text(
                        'PLAY',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // AD + 2× Button
              Expanded(
                child: ElevatedButton(
                  onPressed: _isProcessingAd
                      ? null
                      : () => _showAdAndGiveDoubleReward(game),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E676),
                    foregroundColor: const Color(0xFF040E0A),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 6,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.movie_rounded, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        'AD + 2× (${game.bonusReward * 2})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
