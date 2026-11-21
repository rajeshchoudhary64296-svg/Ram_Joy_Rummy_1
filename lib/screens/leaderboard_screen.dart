import 'package:flutter/material.dart';
import '../services/user_session_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final UserSessionService _session = UserSessionService();

  // Deterministic stable sample leaderboard data (Ranks 1 to 50)
  late List<LeaderboardEntry> _leaderboardEntries;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionUpdate);
    _generateLeaderboard();
  }

  void _onSessionUpdate() {
    if (mounted) {
      _generateLeaderboard();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    super.dispose();
  }

  void _generateLeaderboard() {
    // Top sample player entries
    final List<LeaderboardEntry> samples = [
      const LeaderboardEntry(
          rank: 1, name: 'Royal Flush 👑', coins: 18500, isLocalUser: false),
      const LeaderboardEntry(
          rank: 2, name: 'Casino King 💎', coins: 16200, isLocalUser: false),
      const LeaderboardEntry(
          rank: 3, name: 'Ace Master 🃏', coins: 14800, isLocalUser: false),
      const LeaderboardEntry(
          rank: 4, name: 'Vegas Pro', coins: 12900, isLocalUser: false),
      const LeaderboardEntry(
          rank: 5, name: 'Lucky Streak', coins: 11400, isLocalUser: false),
      const LeaderboardEntry(
          rank: 6, name: 'Rummy Champion', coins: 9800, isLocalUser: false),
      const LeaderboardEntry(
          rank: 7, name: 'Gold Spinner', coins: 8700, isLocalUser: false),
      const LeaderboardEntry(
          rank: 8, name: 'Diamond Jack', coins: 7600, isLocalUser: false),
      const LeaderboardEntry(
          rank: 9, name: 'Fortune Hunter', coins: 6900, isLocalUser: false),
      const LeaderboardEntry(
          rank: 10, name: 'High Roller', coins: 5800, isLocalUser: false),
      const LeaderboardEntry(
          rank: 11, name: 'Star Player', coins: 4900, isLocalUser: false),
      const LeaderboardEntry(
          rank: 12, name: 'Gold Digger', coins: 3800, isLocalUser: false),
    ];

    // Local user's entry based on current coin balance
    final localUserEntry = LeaderboardEntry(
      rank: 0, // Will be computed
      name: '${_session.guestName} (YOU)',
      coins: _session.coinBalance,
      isLocalUser: true,
      avatarPath: _session.selectedAvatar,
    );

    // Merge and sort all 50 entries
    final List<LeaderboardEntry> all = [...samples];

    // Add remaining sample players to reach 50 entries
    final sampleNames = [
      'Card Shark',
      'Velvet Table',
      'Poker Face',
      'Bet Master',
      'Blackjack Pro',
      'Dealer Ace',
      'Chip Collector',
      'Spinning Wheel',
      'Lucky Seven',
      'Gold Vault',
      'Golden Crown',
      'Grand Slam',
      'Royal Flush II',
      'Mega Winner',
      'Casino Queen',
      'Jackpot King',
      'Wild Card',
      'Double Down',
      'Full House',
      'High Stakes',
      'Table Boss',
      'Gold Rush',
      'Ace High',
      'Lucky Dice',
      'Rummy King',
      'Card Wizard',
      'Fortune Wheel',
      'Chip Leader',
      'Vegas Star',
      'Mega Spinner',
      'Royal Hand',
      'Gold Empire',
      'Casino Ace',
      'Diamond Queen',
      'Spin Master',
      'Jackpot Pro',
      'Winner Circle',
      'Lucky Chip',
    ];

    int currentCoins = 3500;
    for (int i = 0; i < sampleNames.length; i++) {
      currentCoins = (currentCoins - 70).clamp(200, 3500);
      all.add(
        LeaderboardEntry(
          rank: 0,
          name: sampleNames[i],
          coins: currentCoins,
          isLocalUser: false,
        ),
      );
    }

    // Insert local user
    all.add(localUserEntry);

    // Sort descending by coin score
    all.sort((a, b) => b.coins.compareTo(a.coins));

    // Assign final ranks 1 to 50
    _leaderboardEntries = [];
    for (int i = 0; i < all.length.clamp(0, 50); i++) {
      _leaderboardEntries.add(all[i].copyWith(rank: i + 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B0E07),
      body: Stack(
        children: [
          // Clean Brushed Grey Wood Background Image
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
                // Top Header Bar
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                      const SizedBox(width: 12),

                      // Title
                      const Text(
                        'LEADERBOARD',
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
                            Shadow(
                              color: Colors.black,
                              offset: Offset(2, 2),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // Top 50 Indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF26140B),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFD700),
                            width: 1.5,
                          ),
                        ),
                        child: const Text(
                          'TOP 50',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFD700),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 4),

                // Scrollable 50 Rank List
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    itemCount: _leaderboardEntries.length,
                    itemBuilder: (context, index) {
                      final entry = _leaderboardEntries[index];
                      return _buildLeaderboardRow(entry);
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

  Widget _buildLeaderboardRow(LeaderboardEntry entry) {
    final bool isTop3 = entry.rank <= 3;
    final bool isLocal = entry.isLocalUser;

    Color borderAccent = const Color(0xFFFFD700);
    Color rowBackground = const Color(0xFF1A100B).withValues(alpha: 0.95);

    if (entry.rank == 1) {
      borderAccent = const Color(0xFFFFD700); // Gold
      rowBackground = const Color(0xFF38230D).withValues(alpha: 0.95);
    } else if (entry.rank == 2) {
      borderAccent = const Color(0xFFE0E0E0); // Silver
      rowBackground = const Color(0xFF232529).withValues(alpha: 0.95);
    } else if (entry.rank == 3) {
      borderAccent = const Color(0xFFCD7F32); // Bronze
      rowBackground = const Color(0xFF2C1910).withValues(alpha: 0.95);
    }

    if (isLocal) {
      rowBackground = const Color(0xFF4A1026).withValues(alpha: 0.98);
      borderAccent = const Color(0xFFFFD700);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: rowBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderAccent,
          width: isTop3 || isLocal ? 2.5 : 1.2,
        ),
        boxShadow: [
          if (isTop3 || isLocal)
            BoxShadow(
              color: borderAccent.withValues(alpha: 0.35),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Rank Badge / Icon
          SizedBox(
            width: 44,
            child: isTop3
                ? Text(
                    entry.rank == 1
                        ? '🥇 1'
                        : entry.rank == 2
                            ? '🥈 2'
                            : '🥉 3',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: borderAccent,
                    ),
                  )
                : Text(
                    '#${entry.rank}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: isLocal
                          ? const Color(0xFFFFD700)
                          : const Color(0xFFB09B8B),
                    ),
                  ),
          ),

          const SizedBox(width: 8),

          // Player Avatar (Enlarged to 42px)
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderAccent, width: 1.8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: Image.asset(
                entry.avatarPath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.account_circle,
                    color: borderAccent,
                    size: 36,
                  );
                },
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Player Name
          Expanded(
            child: Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isLocal || isTop3 ? FontWeight.w900 : FontWeight.w700,
                color: isLocal ? const Color(0xFFFFD700) : const Color(0xFFFFFDD0),
                letterSpacing: 0.5,
              ),
            ),
          ),

          // Coin Score
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/Glossy Gold Coin Stacks with Stars.png',
                width: 20,
                height: 20,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.monetization_on,
                    color: Color(0xFFFFD700),
                    size: 18,
                  );
                },
              ),
              const SizedBox(width: 4),
              Text(
                '${entry.coins}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFFDD0),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LeaderboardEntry {
  final int rank;
  final String name;
  final int coins;
  final bool isLocalUser;
  final String avatarPath;

  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.coins,
    required this.isLocalUser,
    this.avatarPath = 'assets/images/Regal Card Queen Avatar.png',
  });

  LeaderboardEntry copyWith({int? rank}) {
    return LeaderboardEntry(
      rank: rank ?? this.rank,
      name: name,
      coins: coins,
      isLocalUser: isLocalUser,
      avatarPath: avatarPath,
    );
  }
}
