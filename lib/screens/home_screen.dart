import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/user_session_service.dart';
import 'andar_bahar_screen.dart';
import 'aviator_screen.dart';
import 'color_block_screen.dart';
import 'game_zone_screen.dart';
import 'guest_profile_screen.dart';
import 'jackpot_screen.dart';
import 'leaderboard_screen.dart';
import 'math_quiz_screen.dart';
import 'reward_screen.dart';
import 'scratch_card_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'spin_wheel_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentBottomNavIndex = 0;
  final UserSessionService _session = UserSessionService();

  static const String bgAsset =
      'assets/images/Play & Earn Wooden Game Banner.png';

  // Exact 7 game posters in required order
  final List<GameItem> _games = const [
    GameItem(
      title: 'Jackpot',
      assetPath: 'assets/images/Gilded 777 Jackpot Casino Banner.png',
    ),
    GameItem(
      title: 'Spin Wheel',
      assetPath: 'assets/images/Spin Wheel Game Banner.png',
    ),
    GameItem(
      title: 'Math Quiz',
      assetPath: 'assets/images/3D Math Quiz with Books and Lightbulb.png',
    ),
    GameItem(
      title: 'Aviator',
      assetPath: 'assets/images/Aviator x10 Gold Airframe.png',
    ),
    GameItem(
      title: 'Andar Bahar',
      assetPath: 'assets/images/Glossy Andar Bahar Casino Banner.png',
    ),
    GameItem(
      title: 'Color Block',
      assetPath: 'assets/images/Color Block Game Logo.png',
    ),
    GameItem(
      title: 'Scratch Card',
      assetPath: 'assets/images/Glossy Purple Scratch Card Game.png',
    ),
  ];

  bool _hasTriggeredLaunchAd = false;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Enforce Portrait orientation for Home Screen
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Placement 1: App Launch App Open Ad (Triggers AFTER Home Screen is rendered)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasTriggeredLaunchAd) {
        _hasTriggeredLaunchAd = true;
        AdMobService().showAppOpenAdForPlacement('App Launch');
      }
    });
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  bool _isExitDialogShowing = false;

  Future<void> _showExitConfirmationDialog() async {
    if (_isExitDialogShowing) return;
    _isExitDialogShowing = true;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 310,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFF4A1026),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.power_settings_new_rounded,
                    color: Color(0xFFFFD700),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'EXIT GAME',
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
                const SizedBox(height: 10),
                const Text(
                  'Are you sure you want to exit the game?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFFDD0),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C0A16),
                          foregroundColor: const Color(0xFFFFFDD0),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                              color: Color(0xFFFFD700),
                              width: 1.5,
                            ),
                          ),
                          elevation: 3,
                        ),
                        child: const Text(
                          'CANCEL',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          SystemNavigator.pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD700),
                          foregroundColor: const Color(0xFF1B0E07),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 5,
                        ),
                        child: const Text(
                          'EXIT',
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
              ],
            ),
          ),
        );
      },
    );

    _isExitDialogShowing = false;
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    super.dispose();
  }

  bool _isNavigatingToGame = false;

  void _onGameTap(GameItem game) {
    if (_isNavigatingToGame) return;
    _isNavigatingToGame = true;

    Widget? targetScreen;
    if (game.title == 'Jackpot') {
      targetScreen = const JackpotScreen();
    } else if (game.title == 'Spin Wheel') {
      targetScreen = const SpinWheelScreen();
    } else if (game.title == 'Math Quiz') {
      targetScreen = const MathQuizScreen();
    } else if (game.title == 'Aviator') {
      targetScreen = const AviatorScreen();
    } else if (game.title == 'Andar Bahar') {
      targetScreen = const AndarBaharScreen();
    } else if (game.title == 'Color Block') {
      targetScreen = const ColorBlockScreen();
    } else if (game.title == 'Scratch Card') {
      targetScreen = const ScratchCardScreen();
    }

    if (targetScreen == null) {
      _isNavigatingToGame = false;
      return;
    }

    // Interstitial Ads triggered when opening these 3 games: Math Quiz, Aviator (landscape), Color Block.
    // Scratch Card opens directly without Interstitial Ads.
    final bool isSelectedForInterstitial = game.title == 'Math Quiz' ||
        game.title == 'Aviator' ||
        game.title == 'Color Block';

    void launchScreen() {
      if (!mounted) return;
      _isNavigatingToGame = false;
      final bool isLandscapeGame = game.title == 'Aviator' ||
          game.title == 'Jackpot' ||
          game.title == 'Andar Bahar';

      if (isLandscapeGame) {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => targetScreen!,
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 150),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => targetScreen!),
        );
      }
    }

    if (isSelectedForInterstitial) {
      AdMobService().showInterstitialAd(
        onDismissed: launchScreen,
        isLandscape: false,
      );
    } else {
      launchScreen();
    }
  }

  void _openGuestMenu() {
    final rootContext = context;
    showModalBottomSheet(
      context: rootContext,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Color(0xFF1E0E07),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Color(0xFFFFD700), width: 2.5),
              left: BorderSide(color: Color(0xFFFFD700), width: 1.5),
              right: BorderSide(color: Color(0xFFFFD700), width: 1.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black,
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),

                // Header
                const Text(
                  'GUEST MENU',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFFDD0),
                    letterSpacing: 1.5,
                    shadows: [
                      Shadow(
                        color: Color(0xFFFFD700),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Option 1: Guest Profile / Guest Name
                _buildMenuOption(
                  icon: Icons.account_circle_rounded,
                  title: 'Guest Profile / Guest Name',
                  subtitle: _session.guestName,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(rootContext).push(
                      MaterialPageRoute(
                        builder: (_) => const GuestProfileScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Option 2: Leaderboard
                _buildMenuOption(
                  icon: Icons.emoji_events_rounded,
                  title: 'Leaderboard',
                  subtitle: 'Top 50 Ranked Players',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(rootContext).push(
                      MaterialPageRoute(
                        builder: (_) => const LeaderboardScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Option 3: Casino Shop (Casino Shop ONLY, NO Withdrawal)
                _buildMenuOption(
                  icon: Icons.storefront_rounded,
                  title: 'Casino Shop',
                  subtitle: 'Avatars & Gift Cards',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(rootContext).push(
                      MaterialPageRoute(
                        builder: (_) => const CasinoShopScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF2C190E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFFFD700),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF4A1026),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFFFFD700), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFFFFE082).withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFFFD700),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _showExitConfirmationDialog();
      },
      child: Scaffold(
      backgroundColor: const Color(0xFF1B0E07),
      body: Stack(
        children: [
          // 1. Top Header Background Fill
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 95,
            child: Container(
              color: const Color(0xFF23120A),
            ),
          ),

          // 2. Background Image
          Positioned(
            top: 55,
            left: 0,
            right: 0,
            bottom: 0,
            child: Image.asset(
              bgAsset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF2D1E16),
                        Color(0xFF1A0F0A),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 3. Structured Column
          SafeArea(
            child: Column(
              children: [
                _buildFixedTopBar(),

                const SizedBox(height: 155),

                // Vertically Scrollable Game Posters Area
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        // Row 1: Jackpot | Spin Wheel
                        Row(
                          children: [
                            Expanded(child: _buildPosterCard(_games[0])),
                            const SizedBox(width: 10),
                            Expanded(child: _buildPosterCard(_games[1])),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Row 2: Math Quiz | Aviator
                        Row(
                          children: [
                            Expanded(child: _buildPosterCard(_games[2])),
                            const SizedBox(width: 10),
                            Expanded(child: _buildPosterCard(_games[3])),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Row 3: Andar Bahar | Color Block
                        Row(
                          children: [
                            Expanded(child: _buildPosterCard(_games[4])),
                            const SizedBox(width: 10),
                            Expanded(child: _buildPosterCard(_games[5])),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Row 4: Scratch Card
                        _buildWidePosterCard(_games[6]),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // AdMob Banner Ad at Bottom of HomeScreen
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: const AdMobBannerWidget(),
                ),

                // Fixed Bottom Navigation Bar
                _buildFixedBottomNavBar(),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  }

  Widget _buildFixedTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
      child: Row(
        children: [
          InkWell(
            onTap: _openGuestMenu,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF4A1026),
                    Color(0xFF2C0A16),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD700),
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.7),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                  BoxShadow(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.25),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      _session.selectedAvatar,
                      width: 26,
                      height: 26,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.account_circle,
                          color: Color(0xFFFFD700),
                          size: 24,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_session.guestName.length > 8 ? "${_session.guestName.substring(0, 7)}…" : _session.guestName} ∨',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                      letterSpacing: 0.5,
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
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF4A1026),
                    Color(0xFF2C0A16),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD700),
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.7),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                  BoxShadow(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.25),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 26,
                    height: 26,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.monetization_on,
                        color: Color(0xFFFFD700),
                        size: 22,
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_session.coinBalance}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Image.asset(
                    'assets/images/Glossy Green Plus Button with Gold Rim.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF00E676),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 16,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRoundIconButton(
                assetPath: 'assets/images/Glossy Golden 3D Gear Icon.png',
                fallbackIcon: Icons.settings,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(width: 6),
              _buildRoundIconButton(
                assetPath: 'assets/images/Glossy Gold Logout Button.png',
                fallbackIcon: Icons.exit_to_app_rounded,
                onTap: _showExitConfirmationDialog,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundIconButton({
    required String assetPath,
    required IconData fallbackIcon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [
                Color(0xFF5A122E),
                Color(0xFF320819),
              ],
            ),
            border: Border.all(
              color: const Color(0xFFFFD700),
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Center(
              child: Image.asset(
                assetPath,
                width: 26,
                height: 26,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    fallbackIcon,
                    color: const Color(0xFFFFD700),
                    size: 20,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPosterCard(GameItem game) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onGameTap(game),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF140803),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFFFD700),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.8),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: const Color(0xFFFFD700).withValues(alpha: 0.25),
                blurRadius: 10,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: AspectRatio(
              aspectRatio: 1671 / 941,
              child: Image.asset(
                game.assetPath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFF2C190E),
                    child: Center(
                      child: Text(
                        game.title,
                        style: const TextStyle(
                          color: Color(0xFFFFFDD0),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWidePosterCard(GameItem game) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onGameTap(game),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF140803),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFFFD700),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.8),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                blurRadius: 12,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: AspectRatio(
              aspectRatio: 1670 / 941,
              child: Image.asset(
                game.assetPath,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFixedBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF380327),
            Color(0xFF1C0117),
          ],
        ),
        border: const Border(
          top: BorderSide(
            color: Color(0xFFFFD700),
            width: 2.2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.9),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.home_rounded, 'Home'),
              _buildNavItem(1, Icons.stars_rounded, 'Reward', onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const RewardScreen(),
                  ),
                );
              }),
              _buildNavItem(2, Icons.account_balance_wallet_rounded, 'Wallet',
                  onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ShopScreen(),
                  ),
                );
              }),
              _buildNavItem(3, Icons.sports_esports_rounded, 'Game', onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const GameZoneScreen(),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label,
      {VoidCallback? onTap}) {
    final bool isSelected = _currentBottomNavIndex == index;
    final Color itemColor =
        isSelected ? const Color(0xFFFFD700) : const Color(0xFFC0A0B5);

    return InkWell(
      onTap: () {
        setState(() {
          _currentBottomNavIndex = index;
        });
        if (onTap != null) {
          onTap();
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: itemColor,
              size: isSelected ? 26 : 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: isSelected ? 12 : 11,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                color: itemColor,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GameItem {
  final String title;
  final String assetPath;

  const GameItem({
    required this.title,
    required this.assetPath,
  });
}
