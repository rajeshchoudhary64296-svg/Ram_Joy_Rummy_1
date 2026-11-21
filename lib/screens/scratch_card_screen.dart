import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/admob_service.dart';
import '../services/audio_manager.dart';
import '../services/user_session_service.dart';
import 'shop_screen.dart';

class ScratchCardData {
  final int id;
  final String title;
  final int rewardCoins;
  bool isScratched;
  bool isClaimed;

  ScratchCardData({
    required this.id,
    required this.title,
    required this.rewardCoins,
    this.isScratched = false,
    this.isClaimed = false,
  });
}

class ScratchCardScreen extends StatefulWidget {
  const ScratchCardScreen({super.key});

  @override
  State<ScratchCardScreen> createState() => _ScratchCardScreenState();
}

class _ScratchCardScreenState extends State<ScratchCardScreen> {
  final UserSessionService _session = UserSessionService();

  late List<ScratchCardData> _cards;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    _initCardsAndLoadState();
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

  Future<void> _initCardsAndLoadState() async {
    final List<int> defaultRewards = [
      100,
      50,
      200,
      300,
      150,
      500,
    ];

    _cards = List.generate(defaultRewards.length, (index) {
      return ScratchCardData(
        id: index + 1,
        title: 'SCRATCH #${index + 1}',
        rewardCoins: defaultRewards[index],
      );
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final card in _cards) {
        card.isScratched = prefs.getBool('scratch_v2_scratched_${card.id}') ?? false;
        card.isClaimed = prefs.getBool('scratch_v2_claimed_${card.id}') ?? false;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveCardClaimedState(ScratchCardData card) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('scratch_v2_scratched_${card.id}', true);
      await prefs.setBool('scratch_v2_claimed_${card.id}', true);
    } catch (_) {}
  }

  // Show Collect Popup Modal with Rewarded Ad Flow Callback
  void _showCollectRewardPopup(ScratchCardData card) {
    if (card.isClaimed) return;

    AudioManager().playPopupOpen();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 320,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B2416), Color(0xFF040E0A)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFF00E676), width: 3.0),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E676).withValues(alpha: 0.6),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Gold Coin Stack Celebration Icon
                Image.asset(
                  'assets/images/Glossy Gold Coin Stacks with Stars.png',
                  width: 84,
                  height: 84,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                const Text(
                  'SCRATCH WIN!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '+${card.rewardCoins} Coins!',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFFDD0),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 22),

                // COLLECT Button (Triggers Rewarded Ad Callback & Grants Coins On Success)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.of(dialogContext).pop();
                      _showRewardedAdAndRewardUser(card);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E676),
                      foregroundColor: const Color(0xFF040E0A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 8,
                      shadowColor: const Color(0xFF00E676).withValues(alpha: 0.8),
                    ),
                    child: const Text(
                      'COLLECT',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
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

  // Rewarded Ad Callback Flow
  void _showRewardedAdAndRewardUser(ScratchCardData card) {
    if (card.isClaimed) return;

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) {
        _handleCollectCoins(card);
      },
    );
  }

  // Credit Coins & Update Wallet State
  void _handleCollectCoins(ScratchCardData card) async {
    if (card.isClaimed) return;

    AudioManager().vibrateHeavy();
    AudioManager().playCoinCollect();

    await _session.addCoins(card.rewardCoins);
    setState(() {
      card.isScratched = true;
      card.isClaimed = true;
    });

    await _saveCardClaimedState(card);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0B2416),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF00E676), width: 1.8),
          ),
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFF00E676)),
              const SizedBox(width: 10),
              Text(
                '+${card.rewardCoins} Coins collected to wallet! 🪙✨',
                style: const TextStyle(
                  color: Color(0xFFFFFDD0),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        children: [
          // Background Gradient with Glowing Accents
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
                // Top Header Bar
                _buildHeaderBar(),

                const SizedBox(height: 8),

                // Main Scratch Cards 2-Column Grid
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF00E676),
                          ),
                        )
                      : _buildScratchCardsGrid(),
                ),

                // Bottom Fixed Google AdMob Banner Ad Widget
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 4),
                  child: AdMobBannerWidget(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Header Bar with Back Arrow, TASKS title, EARN COINS subtitle, and Balance Pill
  Widget _buildHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Back Arrow Button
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

          // Title Section: TASKS / EARN COINS
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'TASKS',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD700),
                  letterSpacing: 1.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF00E5FF), width: 1.0),
                ),
                child: const Text(
                  'EARN COINS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF00E5FF),
                    letterSpacing: 1.1,
                  ),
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

  // 2-Column Grid of Scratch Cards
  Widget _buildScratchCardsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: _cards.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.82,
        ),
        itemBuilder: (context, index) {
          final card = _cards[index];
          return ScratchCardTile(
            key: ValueKey('scratch_card_${card.id}'),
            card: card,
            onScratchCompleted: () {
              _showCollectRewardPopup(card);
            },
          );
        },
      ),
    );
  }
}

// Individual Scratch Card Widget with Realistic Silver Metallic Coating & Touch Path Scratching
class ScratchCardTile extends StatefulWidget {
  final ScratchCardData card;
  final VoidCallback onScratchCompleted;

  const ScratchCardTile({
    super.key,
    required this.card,
    required this.onScratchCompleted,
  });

  @override
  State<ScratchCardTile> createState() => _ScratchCardTileState();
}

class _ScratchCardTileState extends State<ScratchCardTile> {
  final List<Offset?> _scratchPoints = [];
  bool _isAutoRevealed = false;

  void _addScratchPoint(Offset localPosition) {
    if (widget.card.isClaimed || _isAutoRevealed) return;

    setState(() {
      _scratchPoints.add(localPosition);
    });

    // Check scratch progress (~70% scratch triggers completion)
    if (_scratchPoints.length > 20 && !_isAutoRevealed) {
      _isAutoRevealed = true;
      widget.card.isScratched = true;
      widget.onScratchCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.card.isClaimed) {
      return _buildClaimedCard();
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF142036),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFD700),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.35),
            blurRadius: 10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // Hidden Reward Underneath
            _buildHiddenRewardContent(),

            // Realistic Metallic Silver Scratch Cover Layer with Path Erasing
            if (!_isAutoRevealed && !widget.card.isScratched)
              GestureDetector(
                onPanUpdate: (details) {
                  _addScratchPoint(details.localPosition);
                },
                onPanDown: (details) {
                  _addScratchPoint(details.localPosition);
                },
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _ScratchCoverPainter(points: _scratchPoints),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Hidden Reward Layout Revealed Underneath Scratch Layer
  Widget _buildHiddenRewardContent() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E3828), Color(0xFF0A1E14)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/Glossy Gold Coin Stacks with Stars.png',
              width: 52,
              height: 52,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 8),
            Text(
              '+${widget.card.rewardCoins}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFD700),
              ),
            ),
            const Text(
              'COINS WIN!',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00E676),
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Claimed Card View with Green Checkmark
  Widget _buildClaimedCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B2416), Color(0xFF040E0A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00E676),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E676).withValues(alpha: 0.4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF00E676),
              size: 44,
            ),
            const SizedBox(height: 6),
            Text(
              '+${widget.card.rewardCoins} Coins',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFFDD0),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF00E676).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF00E676), width: 1.0),
              ),
              child: const Text(
                'CLAIMED',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00E676),
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom Scratch Painter Rendering Realistic Metallic Silver Scratch Layer & Path Erasing
class _ScratchCoverPainter extends CustomPainter {
  final List<Offset?> points;

  _ScratchCoverPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;

    canvas.saveLayer(rect, Paint());

    // 1. Render Realistic Metallic Silver/Grey Gradient
    final Paint silverCoverPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFE5E7EB),
          Color(0xFF9CA3AF),
          Color(0xFFD1D5DB),
          Color(0xFF6B7280),
          Color(0xFF9CA3AF),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    canvas.drawRect(rect, silverCoverPaint);

    // 2. Render Metallic Scratch Lines Texture
    final Paint linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 2.0;

    for (double i = -size.height; i < size.width + size.height; i += 16) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        linePaint,
      );
    }

    // 3. Center Text: ✦ SCRATCH HERE ✦
    final TextPainter textPainter = TextPainter(
      text: const TextSpan(
        text: '✦ SCRATCH HERE ✦',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: Color(0xFF374151),
          letterSpacing: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final Offset textOffset = Offset(
      (size.width - textPainter.width) / 2,
      (size.height - textPainter.height) / 2,
    );
    textPainter.paint(canvas, textOffset);

    // 4. Erase Scratched Touch Lines
    final Paint erasePaint = Paint()
      ..blendMode = ui.BlendMode.clear
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 38.0;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, erasePaint);
      } else if (points[i] != null && points[i + 1] == null) {
        canvas.drawCircle(points[i]!, 19.0, erasePaint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScratchCoverPainter oldDelegate) {
    return oldDelegate.points.length != points.length;
  }
}
