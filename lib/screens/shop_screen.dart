import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/user_session_service.dart';

class WithdrawalTargetOption {
  final String dollarAmount;
  final int requiredCoins;

  const WithdrawalTargetOption({
    required this.dollarAmount,
    required this.requiredCoins,
  });
}

class GiftCardItem {
  final String id;
  final String title;
  final String subtitle;
  final int price;
  final String iconAsset;
  final Color bgColor;

  const GiftCardItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.iconAsset,
    required this.bgColor,
  });
}

// Common Gift Cards Data List
const List<GiftCardItem> kGiftCardsList = [
  GiftCardItem(
    id: 'gift_google_play_50',
    title: 'Google Play Gift Card',
    subtitle: '₹50 Gift Card',
    price: 500,
    iconAsset: 'assets/images/Google Play Gradient Triangle.png',
    bgColor: Colors.white,
  ),
  GiftCardItem(
    id: 'gift_amazon_100',
    title: 'Amazon Gift Card',
    subtitle: '₹100 Gift Card',
    price: 1000,
    iconAsset: 'assets/images/Glossy Amazon-Inspired App Icon.png',
    bgColor: Colors.white,
  ),
  GiftCardItem(
    id: 'gift_flipkart_150',
    title: 'Flipkart Gift Card',
    subtitle: '₹150 Gift Card',
    price: 1500,
    iconAsset: 'assets/images/Flipkart Yellow Shopping Bag Logo.png',
    bgColor: Color(0xFFFFF9C4),
  ),
  GiftCardItem(
    id: 'gift_zomato_200',
    title: 'Zomato Gift Card',
    subtitle: '₹200 Gift Card',
    price: 2000,
    iconAsset: 'assets/images/Glossy Zomato Red Button Logo.png',
    bgColor: Color(0xFFE53935),
  ),
  GiftCardItem(
    id: 'gift_swiggy_250',
    title: 'Swiggy Gift Card',
    subtitle: '₹250 Gift Card',
    price: 2500,
    iconAsset: 'assets/images/Glossy Orange Swiggy Logo Icon.png',
    bgColor: Color(0xFFFF9800),
  ),
];

// Common Withdrawal Options List (Minimum $2,500 = 250,000 Coins)
const List<WithdrawalTargetOption> kTargetOptionsList = [
  WithdrawalTargetOption(dollarAmount: '\$2,500', requiredCoins: 250000),
  WithdrawalTargetOption(dollarAmount: '\$5,000', requiredCoins: 500000),
  WithdrawalTargetOption(dollarAmount: '\$7,500', requiredCoins: 750000),
  WithdrawalTargetOption(dollarAmount: '\$10,000', requiredCoins: 1000000),
];

// -----------------------------------------------------------------------------
// 1. ShopScreen (MAIN WALLET SCREEN - Keeps BOTH Withdrawal & Casino Shop together)
// -----------------------------------------------------------------------------
class ShopScreen extends StatefulWidget {
  final int initialIndex;
  const ShopScreen({super.key, this.initialIndex = 0});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen>
    with SingleTickerProviderStateMixin {
  final UserSessionService _session = UserSessionService();
  late TabController _tabController;
  int _selectedTargetIndex = 0;

  bool _hasTriggeredShopAd = false;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialIndex.clamp(0, 1),
    );

    // Placement 3: Casino Shop Entry App Open Ad (Triggers AFTER Shop Screen is rendered)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasTriggeredShopAd) {
        _hasTriggeredShopAd = true;
        AdMobService().showAppOpenAdForPlacement('Casino Shop Entry');
      }
    });
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _redeemGiftCard(GiftCardItem item) async {
    if (_session.coinBalance < item.price) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF4A1010),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent),
                const SizedBox(width: 12),
                Text(
                  'Need ${item.price - _session.coinBalance} more coins!',
                  style: const TextStyle(
                    color: Color(0xFFFFFDD0),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) async {
        final success = await _session.buyShopItem(item.id, item.price);
        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF1E381E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF00E676), width: 1.5),
              ),
              content: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: Color(0xFF00E676)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Successfully redeemed ${item.subtitle}! 🎁',
                      style: const TextStyle(
                        color: Color(0xFFFFFDD0),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedTarget = kTargetOptionsList[_selectedTargetIndex];
    final int currentBalance = _session.coinBalance;
    final int requiredCoins = selectedTarget.requiredCoins;
    final double progressRatio = (currentBalance / requiredCoins).clamp(0.0, 1.0);
    final int progressPercentage = (progressRatio * 100).toInt();
    final int coinsNeeded = max(0, requiredCoins - currentBalance);
    final double dollarEquivalent = currentBalance / 100.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Color(0xFF142036),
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
                _buildHeaderBar('WALLET'),

                const SizedBox(height: 6),

                // Navigation Tabs for Wallet Screen (Withdrawal vs Gift Cards Shop)
                TabBar(
                  controller: _tabController,
                  indicatorColor: const Color(0xFF00E676),
                  indicatorWeight: 3.0,
                  labelColor: const Color(0xFF00E676),
                  unselectedLabelColor: const Color(0xFF8E9BBA),
                  labelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                  tabs: const [
                    Tab(text: 'CASHOUT & WITHDRAWAL'),
                    Tab(text: 'CASINO GIFT CARDS'),
                  ],
                ),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildWithdrawalTabContent(
                        selectedTarget: selectedTarget,
                        currentBalance: currentBalance,
                        requiredCoins: requiredCoins,
                        progressRatio: progressRatio,
                        progressPercentage: progressPercentage,
                        coinsNeeded: coinsNeeded,
                        dollarEquivalent: dollarEquivalent,
                        onTargetSelected: (index) {
                          setState(() {
                            _selectedTargetIndex = index;
                          });
                        },
                      ),

                      _buildGiftCardsTabContent(
                        onRedeem: _redeemGiftCard,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBar(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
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

          const SizedBox(width: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF00E676).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF00E676), width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF00E676), size: 16),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF00E676),
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF142036),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
                width: 1.2,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_outlined, color: Color(0xFF00E5FF), size: 16),
                SizedBox(width: 6),
                Text(
                  'Secure',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00E5FF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. CasinoShopScreen (STANDALONE CASINO SHOP SCREEN - NO WITHDRAWAL AT ALL)
// -----------------------------------------------------------------------------
class CasinoShopScreen extends StatefulWidget {
  const CasinoShopScreen({super.key});

  @override
  State<CasinoShopScreen> createState() => _CasinoShopScreenState();
}

class _CasinoShopScreenState extends State<CasinoShopScreen> {
  final UserSessionService _session = UserSessionService();

  bool _hasTriggeredCasinoShopAd = false;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Placement 3: Casino Shop Entry App Open Ad (Triggers AFTER Casino Shop Screen is rendered)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasTriggeredCasinoShopAd) {
        _hasTriggeredCasinoShopAd = true;
        AdMobService().showAppOpenAdForPlacement('Casino Shop Entry');
      }
    });
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    super.dispose();
  }

  Future<void> _redeemGiftCard(GiftCardItem item) async {
    if (_session.coinBalance < item.price) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF4A1010),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent),
                const SizedBox(width: 12),
                Text(
                  'Need ${item.price - _session.coinBalance} more coins!',
                  style: const TextStyle(
                    color: Color(0xFFFFFDD0),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) async {
        final success = await _session.buyShopItem(item.id, item.price);
        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF1E381E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF00E676), width: 1.5),
              ),
              content: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: Color(0xFF00E676)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Successfully redeemed ${item.subtitle}! 🎁',
                      style: const TextStyle(
                        color: Color(0xFFFFFDD0),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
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
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Color(0xFF142036),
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
                // Header Bar for Casino Shop Only
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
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

                      const SizedBox(width: 12),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.storefront_rounded, color: Color(0xFFFFD700), size: 18),
                            SizedBox(width: 6),
                            Text(
                              'CASINO SHOP',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFFD700),
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // Coin Balance Container
                      Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF142036),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Casino Shop Content ONLY (No Withdrawal Tab or Entry!)
                Expanded(
                  child: _buildGiftCardsTabContent(
                    onRedeem: _redeemGiftCard,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 3. WithdrawalScreen (STANDALONE WITHDRAWAL SCREEN)
// -----------------------------------------------------------------------------
class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final UserSessionService _session = UserSessionService();
  int _selectedTargetIndex = 0;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedTarget = kTargetOptionsList[_selectedTargetIndex];
    final int currentBalance = _session.coinBalance;
    final int requiredCoins = selectedTarget.requiredCoins;
    final double progressRatio = (currentBalance / requiredCoins).clamp(0.0, 1.0);
    final int progressPercentage = (progressRatio * 100).toInt();
    final int coinsNeeded = max(0, requiredCoins - currentBalance);
    final double dollarEquivalent = currentBalance / 100.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Color(0xFF142036),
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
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

                      const SizedBox(width: 12),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E676).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF00E676), width: 1.5),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.payments_rounded, color: Color(0xFF00E676), size: 16),
                            SizedBox(width: 6),
                            Text(
                              'CASHOUT & WITHDRAWAL',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF00E676),
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF142036),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
                            width: 1.2,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shield_outlined, color: Color(0xFF00E5FF), size: 16),
                            SizedBox(width: 6),
                            Text(
                              'Secure',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00E5FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                Expanded(
                  child: _buildWithdrawalTabContent(
                    selectedTarget: selectedTarget,
                    currentBalance: currentBalance,
                    requiredCoins: requiredCoins,
                    progressRatio: progressRatio,
                    progressPercentage: progressPercentage,
                    coinsNeeded: coinsNeeded,
                    dollarEquivalent: dollarEquivalent,
                    onTargetSelected: (index) {
                      setState(() {
                        _selectedTargetIndex = index;
                      });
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
}

// -----------------------------------------------------------------------------
// Helper Build Functions
// -----------------------------------------------------------------------------

Widget _buildWithdrawalTabContent({
  required WithdrawalTargetOption selectedTarget,
  required int currentBalance,
  required int requiredCoins,
  required double progressRatio,
  required int progressPercentage,
  required int coinsNeeded,
  required double dollarEquivalent,
  required Function(int index) onTargetSelected,
}) {
  return SingleChildScrollView(
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDollarWalletBalanceCard(currentBalance, dollarEquivalent),

        const SizedBox(height: 16),

        _buildFeatureBadgesRow(),

        const SizedBox(height: 20),

        _buildSectionTitle('Select Withdrawal Amount'),

        const SizedBox(height: 12),

        _buildWithdrawalTargetOptionsGrid(onTargetSelected),

        const SizedBox(height: 20),

        _buildCircularProgressCard(
          selectedTarget,
          currentBalance,
          requiredCoins,
          progressRatio,
          progressPercentage,
          coinsNeeded,
        ),

        const SizedBox(height: 16),

        const Center(child: AdMobBannerWidget()),

        const SizedBox(height: 16),

        Builder(
          builder: (context) {
            return SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  foregroundColor: const Color(0xFF040E1A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 6,
                ),
                child: const Text(
                  'Keep Earning Coins',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 24),

        const Center(
          child: Text(
            'Only virtual coins',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7280),
              letterSpacing: 0.6,
            ),
          ),
        ),

        const SizedBox(height: 24),
      ],
    ),
  );
}

Widget _buildGiftCardsTabContent({
  required Function(GiftCardItem item) onRedeem,
}) {
  return SingleChildScrollView(
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Column(
      children: [
        Container(
          width: double.infinity,
          height: 105,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.8),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/images/redeem_your_coins_transparent.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3D2314), Color(0xFF1E1008)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFFFD700),
                      width: 2,
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Redeem Your Coins',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFFFDD0),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Get Gift Cards & Rewards',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFFFE082),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),

        ...kGiftCardsList.map((item) => _buildGiftCardRow(item, onRedeem)),

        const SizedBox(height: 12),

        const Center(child: AdMobBannerWidget()),

        const SizedBox(height: 20),
      ],
    ),
  );
}

Widget _buildDollarWalletBalanceCard(int currentBalance, double dollarEquivalent) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF0F3822), Color(0xFF061E12)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0xFF00E676), width: 2.2),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF00E676).withValues(alpha: 0.4),
          blurRadius: 20,
          spreadRadius: 1,
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Available Balance',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFFA7F3D0),
                letterSpacing: 0.5,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF00E676).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF00E676), width: 1.2),
              ),
              child: const Text(
                'READY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00E676),
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text(
              '\$',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              dollarEquivalent.toStringAsFixed(2),
              style: const TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 16,
                    height: 16,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.monetization_on,
                          color: Color(0xFFFFD700), size: 14);
                    },
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$currentBalance Coins',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              '100 coins = \$1 USD',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6EE7B7),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _buildFeatureBadgesRow() {
  return Row(
    children: [
      Expanded(
        child: _buildBadgeCard(
          icon: Icons.check_circle_rounded,
          title: '\$2,500',
          subtitle: 'Minimum',
          accentColor: const Color(0xFF00E676),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _buildBadgeCard(
          icon: Icons.access_time_rounded,
          title: '24 hrs',
          subtitle: 'Payout Time',
          accentColor: const Color(0xFF00E5FF),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _buildBadgeCard(
          icon: Icons.lock_outline_rounded,
          title: '256-bit',
          subtitle: 'Encryption',
          accentColor: const Color(0xFFFFD700),
        ),
      ),
    ],
  );
}

Widget _buildBadgeCard({
  required IconData icon,
  required String title,
  required String subtitle,
  required Color accentColor,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF142036).withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: accentColor.withValues(alpha: 0.4),
        width: 1.5,
      ),
    ),
    child: Column(
      children: [
        Icon(icon, color: accentColor, size: 22),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF8E9BBA),
          ),
        ),
      ],
    ),
  );
}

Widget _buildSectionTitle(String title) {
  return Row(
    children: [
      Container(
        width: 4,
        height: 18,
        decoration: BoxDecoration(
          color: const Color(0xFF00E676),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    ],
  );
}

Widget _buildWithdrawalTargetOptionsGrid(Function(int index) onTargetSelected) {
  return GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: kTargetOptionsList.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.7,
    ),
    itemBuilder: (context, index) {
      final option = kTargetOptionsList[index];
      // default selection
      final bool isSelected = index == 0;

      return InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTargetSelected(index);
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFF0F3822), Color(0xFF061E12)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : const LinearGradient(
                    colors: [Color(0xFF142036), Color(0xFF0A0E1A)],
                  ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF00E676)
                  : const Color(0xFF1E293B),
              width: isSelected ? 2.5 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF00E676).withValues(alpha: 0.4)
                    : Colors.black.withValues(alpha: 0.4),
                blurRadius: isSelected ? 12 : 6,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    option.dollarAmount,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF00E676),
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${option.requiredCoins} coins',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? const Color(0xFFA7F3D0) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildCircularProgressCard(
  WithdrawalTargetOption selectedTarget,
  int currentBalance,
  int requiredCoins,
  double progressRatio,
  int progressPercentage,
  int coinsNeeded,
) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFF142036),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
        width: 1.5,
      ),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Withdrawal Progress',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            Text(
              'Target: ${selectedTarget.dollarAmount}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00E5FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            SizedBox(
              width: 86,
              height: 86,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 86,
                    height: 86,
                    child: CircularProgressIndicator(
                      value: progressRatio,
                      strokeWidth: 9.0,
                      backgroundColor: const Color(0xFF0A0E1A),
                      color: const Color(0xFF00E676),
                    ),
                  ),
                  Text(
                    '$progressPercentage%',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 18),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coinsNeeded > 0
                        ? '$coinsNeeded coins still needed'
                        : 'Target reached!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: coinsNeeded > 0
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF00E676),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$currentBalance / $requiredCoins coins',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _buildGiftCardRow(GiftCardItem item, Function(GiftCardItem item) onRedeem) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF142036),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: const Color(0xFFFFD700),
        width: 2.0,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.7),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: const Color(0xFFFFD700).withValues(alpha: 0.2),
          blurRadius: 8,
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 64,
          height: 64,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: item.bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFFFD700),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              item.iconAsset,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.card_giftcard_rounded,
                  color: Color(0xFF2C190E),
                  size: 38,
                );
              },
            ),
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFFDD0),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Image.asset(
                    'assets/images/Glossy Gold Coin Stacks with Stars.png',
                    width: 18,
                    height: 18,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${item.price} Coins',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 10),

        ElevatedButton(
          onPressed: () => onRedeem(item),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFD700),
            foregroundColor: const Color(0xFF1B0E07),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
          ),
          child: const Text(
            'BUY',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ],
    ),
  );
}
