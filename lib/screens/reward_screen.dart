import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/admob_service.dart';
import '../services/user_session_service.dart';
import 'scratch_card_screen.dart';
import 'shop_screen.dart';

class DailyRewardItem {
  final int index;
  final String title;
  final int rewardCoins;
  bool isClaimed;

  DailyRewardItem({
    required this.index,
    required this.title,
    required this.rewardCoins,
    this.isClaimed = false,
  });
}

class RewardScreen extends StatefulWidget {
  const RewardScreen({super.key});

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  final UserSessionService _session = UserSessionService();

  late List<DailyRewardItem> _dailyCards;
  bool _isLoading = true;
  bool _isProcessingAd = false;

  bool _hasTriggeredRewardAd = false;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    _initDailyRewardsAndLoadState();

    // Placement 4: Rewards Area Entry App Open Ad (Triggers AFTER Rewards Screen is rendered)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasTriggeredRewardAd) {
        _hasTriggeredRewardAd = true;
        AdMobService().showAppOpenAdForPlacement('Rewards Area Entry');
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

  // Initialize 5 Daily Reward Cards (+200 coins each = 1000 max daily)
  Future<void> _initDailyRewardsAndLoadState() async {
    _dailyCards = List.generate(5, (i) {
      return DailyRewardItem(
        index: i + 1,
        title: 'DAILY CARD #${i + 1}',
        rewardCoins: 200,
      );
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final String todayDate = DateTime.now().toIso8601String().substring(0, 10);
      final String savedDate = prefs.getString('daily_reward_date') ?? '';

      if (savedDate == todayDate) {
        for (int i = 0; i < 5; i++) {
          _dailyCards[i].isClaimed =
              prefs.getBool('daily_reward_claimed_$i') ?? false;
        }
      } else {
        // Next day refresh: reset all 5 cards for the new day
        await prefs.setString('daily_reward_date', todayDate);
        for (int i = 0; i < 5; i++) {
          await prefs.setBool('daily_reward_claimed_$i', false);
          _dailyCards[i].isClaimed = false;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveDailyRewardClaimedState(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String todayDate = DateTime.now().toIso8601String().substring(0, 10);
      await prefs.setString('daily_reward_date', todayDate);
      await prefs.setBool('daily_reward_claimed_${index - 1}', true);
    } catch (_) {}
  }

  // Rewarded Ad Flow Callback to Collect 200 Coins for Daily Card
  void _showRewardedAdAndCollectDailyCard(DailyRewardItem card) {
    if (card.isClaimed || _isProcessingAd) return;

    setState(() {
      _isProcessingAd = true;
    });

    HapticFeedback.lightImpact();

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) async {
        await _session.addCoins(card.rewardCoins);

        if (mounted) {
          setState(() {
            card.isClaimed = true;
          });
        }

        await _saveDailyRewardClaimedState(card.index);

        HapticFeedback.heavyImpact();

        if (mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF0B2416),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF00E676), width: 1.8),
              ),
              content: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFFFFD700), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${card.title} Claimed! +200 Coins Added! 🪙✨',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFFFDD0),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    int claimedCount = _isLoading
        ? 0
        : _dailyCards.where((c) => c.isClaimed).length;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        children: [
          // Background Gradient with Glowing Casino Accents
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
                // Top Header Bar (Back Arrow, Title, Wallet Balance)
                _buildHeaderBar(),

                const SizedBox(height: 6),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Casino Shop Banner Card
                        _buildCasinoShopCard(),

                        const SizedBox(height: 18),

                        // 2. Scratch Cards Quick Banner
                        _buildScratchCardBanner(),

                        const SizedBox(height: 16),

                        // 3. Google AdMob Native Advanced Test Ad Component
                        const AdMobNativeWidget(height: 110),

                        const SizedBox(height: 16),

                        // 4. Daily Reward Section Title & Subtitle
                        _buildDailyRewardSectionHeader(claimedCount),

                        const SizedBox(height: 12),

                        // 4. 5 Daily Reward Cards
                        _isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFFFFD700),
                                ),
                              )
                            : Column(
                                children: List.generate(_dailyCards.length, (i) {
                                  return _buildDailyRewardCard(_dailyCards[i]);
                                }),
                              ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 1. Top Header Bar (Fully Responsive Layout with Zero Overflow)
  Widget _buildHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // Back Arrow Button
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
                size: 22,
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Screen Title (Flexible to adapt dynamically on smaller devices)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'REWARDS & BONUS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD700),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'DAILY COIN UNLOCKS',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF00E5FF),
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Responsive Coin Balance Pill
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF142036),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 20,
                    height: 20,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${_session.coinBalance}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                      ),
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

  // 2. Casino Shop Banner Card (Navigates to CasinoShopScreen)
  Widget _buildCasinoShopCard() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const CasinoShopScreen(),
            ),
          );
        },
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF380826), Color(0xFF1C0413)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFFFD700), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                blurRadius: 14,
              ),
            ],
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/Glossy Casino Gift Shop Icon.png',
                width: 60,
                height: 60,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.storefront_rounded,
                    color: Color(0xFFFFD700),
                    size: 52,
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CASINO SHOP',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD700),
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Redeem coins for real gift cards & shop rewards!',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD700),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'VISIT SHOP',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1B0E07),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Quick Scratch Card Banner
  Widget _buildScratchCardBanner() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const ScratchCardScreen(),
            ),
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2B0A42), Color(0xFF150424)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF00E5FF), width: 2.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/Glossy Purple Scratch Card Game.png',
                width: 42,
                height: 42,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.style_rounded,
                    color: Color(0xFF00E5FF),
                    size: 34,
                  );
                },
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PLAY SCRATCH CARDS',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF00E5FF),
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      'Scratch metallic cards & earn up to 500 coins each!',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Color(0xFF00E5FF),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Daily Reward Section Header
  Widget _buildDailyRewardSectionHeader(int claimedCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: const Text(
                  'DAILY REWARDS',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF142036),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
              ),
              child: Text(
                '$claimedCount / 5 CLAIMED',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00E676),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Unlock 5 daily reward cards (+200 coins each = 1,000 daily max)!',
          style: TextStyle(
            fontSize: 11,
            color: Color(0xFFFFFDD0),
          ),
        ),
      ],
    );
  }

  // Individual Daily Reward Card Widget
  Widget _buildDailyRewardCard(DailyRewardItem card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: card.isClaimed
            ? const Color(0xFF0B2416)
            : const Color(0xFF142036),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: card.isClaimed
              ? const Color(0xFF00E676)
              : const Color(0xFFFFD700),
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: card.isClaimed
                ? const Color(0xFF00E676).withValues(alpha: 0.35)
                : Colors.black.withValues(alpha: 0.6),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon State (Lock vs Green Checkmark)
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: card.isClaimed
                  ? const Color(0xFF00E676).withValues(alpha: 0.2)
                  : const Color(0xFFFFD700).withValues(alpha: 0.15),
              border: Border.all(
                color: card.isClaimed
                    ? const Color(0xFF00E676)
                    : const Color(0xFFFFD700),
                width: 1.5,
              ),
            ),
            child: Icon(
              card.isClaimed
                  ? Icons.check_circle_rounded
                  : Icons.lock_clock_rounded,
              color: card.isClaimed
                  ? const Color(0xFF00E676)
                  : const Color(0xFFFFD700),
              size: 24,
            ),
          ),

          const SizedBox(width: 12),

          // Title & Coins Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: card.isClaimed
                        ? const Color(0xFF00E676)
                        : const Color(0xFFFFD700),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Image.asset(
                      'assets/images/Glossy Gold Coin Stacks with Stars.png',
                      width: 18,
                      height: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '+${card.rewardCoins} Coins',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Action Button (COLLECT vs CLAIMED)
          card.isClaimed
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: const Color(0xFF00E676), width: 1.2),
                  ),
                  child: const Text(
                    'CLAIMED',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF00E676),
                      letterSpacing: 0.8,
                    ),
                  ),
                )
              : ElevatedButton(
                  onPressed: _isProcessingAd
                      ? null
                      : () => _showRewardedAdAndCollectDailyCard(card),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E676),
                    foregroundColor: const Color(0xFF040E0A),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                  ),
                  child: const Text(
                    'COLLECT',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
