import 'dart:math';
import 'package:flutter/material.dart';
import '../models/math_quiz_question.dart';
import '../services/admob_service.dart';
import '../services/audio_manager.dart';
import '../services/user_session_service.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

enum QuizScreenState {
  chooseLevel,
  playingQuestion,
  result,
}

class MathQuizScreen extends StatefulWidget {
  const MathQuizScreen({super.key});

  @override
  State<MathQuizScreen> createState() => _MathQuizScreenState();
}

class _MathQuizScreenState extends State<MathQuizScreen> {
  final UserSessionService _session = UserSessionService();
  final Random _random = Random();

  QuizScreenState _gameState = QuizScreenState.chooseLevel;
  QuizDifficulty _selectedDifficulty = QuizDifficulty.easy;

  late List<MathQuestion> _activeQuestions;
  int _currentQuestionIndex = 0;
  int _correctAnswersCount = 0;
  int _coinsEarnedThisSession = 0;
  int? _selectedOptionIndex;
  bool _isAnswerSubmitted = false;

  bool _isRewardCoinsCollected = false;
  bool _isCollectingReward = false;
  bool _isNavigatingAd = false;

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

  // Get Coins Per Question for active difficulty
  int get _coinsPerCorrectAnswer {
    switch (_selectedDifficulty) {
      case QuizDifficulty.easy:
        return 30;
      case QuizDifficulty.medium:
        return 60;
      case QuizDifficulty.hard:
        return 100;
    }
  }

  // Start Level Quiz
  void _startQuiz(QuizDifficulty difficulty) {
    List<MathQuestion> bank;
    switch (difficulty) {
      case QuizDifficulty.easy:
        bank = List.from(MathQuestion.easyBank);
        break;
      case QuizDifficulty.medium:
        bank = List.from(MathQuestion.mediumBank);
        break;
      case QuizDifficulty.hard:
        bank = List.from(MathQuestion.hardBank);
        break;
    }

    bank.shuffle(_random);
    _activeQuestions = bank.take(3).toList();

    setState(() {
      _selectedDifficulty = difficulty;
      _currentQuestionIndex = 0;
      _correctAnswersCount = 0;
      _coinsEarnedThisSession = 0;
      _isRewardCoinsCollected = false;
      _isCollectingReward = false;
      _isNavigatingAd = false;
      _selectedOptionIndex = null;
      _isAnswerSubmitted = false;
      _gameState = QuizScreenState.playingQuestion;
    });
  }

  // Select & Submit Answer
  void _selectAnswer(int optionIndex) async {
    if (_isAnswerSubmitted) return;

    final currentQuestion = _activeQuestions[_currentQuestionIndex];
    final bool isCorrect = optionIndex == currentQuestion.correctOptionIndex;

    setState(() {
      _selectedOptionIndex = optionIndex;
      _isAnswerSubmitted = true;
    });

    if (isCorrect) {
      final coins = _coinsPerCorrectAnswer;
      _correctAnswersCount++;
      _coinsEarnedThisSession += coins;
      AudioManager().playMathCorrect();
    } else {
      AudioManager().playMathWrong();
    }

    // Delay 1.2s to show answer highlight before advancing
    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;

    if (_currentQuestionIndex < _activeQuestions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedOptionIndex = null;
        _isAnswerSubmitted = false;
      });
    } else {
      // Quiz Complete -> Show Result View
      setState(() {
        _gameState = QuizScreenState.result;
      });
    }
  }

  // Requirement 1: Rewarded Test Ad on COLLECT Button (Coins credited ONLY on callback)
  void _handleCollectCoinsAd() {
    if (_isRewardCoinsCollected || _isCollectingReward || _coinsEarnedThisSession <= 0) {
      return;
    }

    setState(() {
      _isCollectingReward = true;
    });

    AdMobService().showRewardedAd(
      onRewardEarned: (amount) async {
        await _session.addCoins(_coinsEarnedThisSession);
        AudioManager().playCoinCollect();
        if (mounted) {
          setState(() {
            _isRewardCoinsCollected = true;
            _isCollectingReward = false;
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
              content: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFFFFD700)),
                  const SizedBox(width: 10),
                  Text(
                    '+$_coinsEarnedThisSession Coins credited to wallet! 🪙✨',
                    style: const TextStyle(
                      color: Color(0xFFFFFDD0),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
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
            _isCollectingReward = false;
          });
        }
      },
    );
  }

  // Requirement 2: Interstitial Test Ad on PLAY AGAIN
  void _handlePlayAgainAd() {
    if (_isNavigatingAd) return;
    _isNavigatingAd = true;

    AdMobService().showInterstitialAd(
      onDismissed: () {
        if (mounted) {
          _isNavigatingAd = false;
          _startQuiz(_selectedDifficulty);
        }
      },
    );
  }

  // Requirement 3: Interstitial Test Ad on CHANGE LEVEL
  void _handleChangeLevelAd() {
    if (_isNavigatingAd) return;
    _isNavigatingAd = true;

    AdMobService().showInterstitialAd(
      onDismissed: () {
        if (mounted) {
          setState(() {
            _isNavigatingAd = false;
            _gameState = QuizScreenState.chooseLevel;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B0E07),
      body: Stack(
        children: [
          // Original Clean Brushed-Wood Background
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
                // Top Header Bar (Back button, Title, Coin Balance)
                _buildTopHeaderBar(),

                // Dynamic Body based on Game State
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: _buildCurrentStateView(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Router for Current Game State
  Widget _buildCurrentStateView() {
    switch (_gameState) {
      case QuizScreenState.chooseLevel:
        return _buildChooseLevelView();
      case QuizScreenState.playingQuestion:
        return _buildPlayingQuestionView();
      case QuizScreenState.result:
        return _buildResultView();
    }
  }

  // 1. CHOOSE LEVEL VIEW
  Widget _buildChooseLevelView() {
    return SingleChildScrollView(
      key: const ValueKey('chooseLevel'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          // Header Mind Asset Image (Glossy Pink Brain Icon.png)
          Image.asset(
            'assets/images/Glossy Pink Brain Icon.png',
            height: 90,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Image.asset(
                'assets/images/3D Math Quiz with Books and Lightbulb.png',
                height: 90,
                fit: BoxFit.contain,
              );
            },
          ),

          const SizedBox(height: 8),

          const Text(
            'CHOOSE LEVEL',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFFFDD0),
              letterSpacing: 1.8,
              shadows: [
                Shadow(
                  color: Color(0xFFFFD700),
                  blurRadius: 10,
                ),
                Shadow(
                  color: Colors.black,
                  offset: Offset(2, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          Text(
            '3 simple questions per level.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFE082).withValues(alpha: 0.9),
            ),
          ),

          const SizedBox(height: 18),

          // 3 Large Premium Level Cards (EASY, MEDIUM, HARD)
          _buildLevelCard(
            title: 'EASY',
            subtitle: 'Simple Addition & Subtraction',
            rewardText: '30 Coins / Answer (Max 90 Coins)',
            cardColor: const Color(0xFF1E381E),
            borderColor: const Color(0xFF00E676),
            onTap: () => _startQuiz(QuizDifficulty.easy),
          ),

          const SizedBox(height: 14),

          _buildLevelCard(
            title: 'MEDIUM',
            subtitle: 'Multiplication & Division',
            rewardText: '60 Coins / Answer (Max 180 Coins)',
            cardColor: const Color(0xFF38230D),
            borderColor: const Color(0xFFFFD700),
            onTap: () => _startQuiz(QuizDifficulty.medium),
          ),

          const SizedBox(height: 14),

          _buildLevelCard(
            title: 'HARD',
            subtitle: 'Multi-Step Math Logic',
            rewardText: '100 Coins / Answer (Max 300 Coins)',
            cardColor: const Color(0xFF4A1010),
            borderColor: const Color(0xFFFF5252),
            onTap: () => _startQuiz(QuizDifficulty.hard),
          ),

          const SizedBox(height: 16),

          // Google AdMob Native Advanced Test Ad Component (Choose Level View)
          const AdMobNativeWidget(height: 110),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevelCard({
    required String title,
    required String subtitle,
    required String rewardText,
    required Color cardColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.7),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: borderColor.withValues(alpha: 0.25),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon Badge
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Icon(
                  Icons.psychology_rounded,
                  color: borderColor,
                  size: 32,
                ),
              ),

              const SizedBox(width: 16),

              // Title & Subtitle Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: borderColor,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        rewardText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: borderColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Right Arrow Chevron
              Icon(
                Icons.play_circle_fill_rounded,
                color: borderColor,
                size: 32,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 2. PLAYING QUESTION VIEW (Q 1/3, Q 2/3, Q 3/3)
  Widget _buildPlayingQuestionView() {
    final currentQuestion = _activeQuestions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / 3;

    return SingleChildScrollView(
      key: ValueKey('question_$_currentQuestionIndex'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          // Progress Bar & Question Counter
          Row(
            children: [
              Text(
                'Q ${_currentQuestionIndex + 1}/3',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: const Color(0xFF2C190E),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFFFFD700),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Large Question Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1A100B).withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFFFD700),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.8),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'Solve Problem:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFFE082).withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  currentQuestion.questionText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFFDD0),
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
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3 Option Cards (A, B, C)
          ...List.generate(3, (optionIndex) {
            final optionText = currentQuestion.options[optionIndex];
            final optionLabel = optionIndex == 0
                ? 'A'
                : optionIndex == 1
                    ? 'B'
                    : 'C';

            Color optionBg = const Color(0xFF1A100B).withValues(alpha: 0.95);
            Color optionBorder = const Color(0xFFFFD700);

            if (_isAnswerSubmitted) {
              if (optionIndex == currentQuestion.correctOptionIndex) {
                optionBg = const Color(0xFF1E381E); // Green correct
                optionBorder = const Color(0xFF00E676);
              } else if (optionIndex == _selectedOptionIndex) {
                optionBg = const Color(0xFF4A1010); // Red wrong
                optionBorder = const Color(0xFFFF5252);
              }
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isAnswerSubmitted
                      ? null
                      : () => _selectAnswer(optionIndex),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      color: optionBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: optionBorder, width: 2.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.6),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.3),
                            shape: BoxShape.circle,
                            border: Border.all(color: optionBorder, width: 1.5),
                          ),
                          child: Center(
                            child: Text(
                              optionLabel,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: optionBorder,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            optionText,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFFDD0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // 3. QUIZ RESULT VIEW (MODIFIED WITH COLLECT BUTTON & REWARDED AD FLOW)
  Widget _buildResultView() {
    String resultTitle = 'WELL DONE!';
    IconData resultIcon = Icons.emoji_events_rounded;
    Color iconColor = const Color(0xFFFFD700);

    if (_correctAnswersCount == 3) {
      resultTitle = 'EXCELLENT! PERFECT SCORE!';
      resultIcon = Icons.stars_rounded;
      iconColor = const Color(0xFFFFD700);
    } else if (_correctAnswersCount == 2) {
      resultTitle = 'WELL DONE!';
      resultIcon = Icons.thumb_up_alt_rounded;
      iconColor = const Color(0xFF69F0AE);
    } else if (_correctAnswersCount == 1) {
      resultTitle = 'GOOD TRY!';
      resultIcon = Icons.sentiment_satisfied_alt_rounded;
      iconColor = const Color(0xFFFFB74D);
    } else {
      resultTitle = 'TRY AGAIN!';
      resultIcon = Icons.refresh_rounded;
      iconColor = const Color(0xFFFF5252);
    }

    return SingleChildScrollView(
      key: const ValueKey('resultView'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          // 1. Top Result Icon
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2C0A16),
              border: Border.all(color: iconColor, width: 3.0),
              boxShadow: [
                BoxShadow(
                  color: iconColor.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 3,
                ),
              ],
            ),
            child: Icon(
              resultIcon,
              size: 56,
              color: iconColor,
            ),
          ),

          const SizedBox(height: 12),

          // 2. Dynamic Heading
          Text(
            resultTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: iconColor,
              letterSpacing: 1.8,
              shadows: [
                Shadow(
                  color: iconColor.withValues(alpha: 0.6),
                  blurRadius: 10,
                ),
                const Shadow(
                  color: Colors.black,
                  offset: Offset(2, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Score Badge
          Text(
            'Score: $_correctAnswersCount / 3 Correct',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFFFDD0),
              letterSpacing: 0.8,
            ),
          ),

          const SizedBox(height: 20),

          // 3. COINS EARNED Card with COLLECT Button (Requirement 1)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2D120A), Color(0xFF140803)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD700), width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.35),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'COINS EARNED',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                if (_isRewardCoinsCollected) ...[
                  // Claimed Badge State
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E381E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF00E676), width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded, color: Color(0xFF00E676), size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'CLAIMED +$_coinsEarnedThisSession COINS',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF00E676),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (_coinsEarnedThisSession > 0) ...[
                  // Prominent COLLECT Button (Triggers Rewarded Test Ad)
                  SizedBox(
                    width: 230,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isCollectingReward ? null : _handleCollectCoinsAd,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E676),
                        foregroundColor: const Color(0xFF040E0A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 6,
                        shadowColor: const Color(0xFF00E676).withValues(alpha: 0.8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/Glossy Gold Coin Stacks with Stars.png',
                            width: 24,
                            height: 24,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'COLLECT (+$_coinsEarnedThisSession)',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // 0 Coins Earned
                  const Text(
                    '0 Coins',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 4. PLAY AGAIN Button with Interstitial Test Ad (Requirement 2)
          SizedBox(
            width: 220,
            height: 52,
            child: ElevatedButton(
              onPressed: _handlePlayAgainAd,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF311B92),
                foregroundColor: const Color(0xFFFFFDD0),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFFFD700), width: 2.0),
                ),
                elevation: 8,
              ),
              child: const Text(
                'PLAY AGAIN',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: Color(0xFFFFFDD0),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 5. CHANGE LEVEL Button with Interstitial Test Ad (Requirement 3)
          SizedBox(
            width: 220,
            height: 48,
            child: ElevatedButton(
              onPressed: _handleChangeLevelAd,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF004D40),
                foregroundColor: const Color(0xFFFFFDD0),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFFFD700), width: 1.8),
                ),
                elevation: 6,
              ),
              child: const Text(
                'CHANGE LEVEL',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Color(0xFFFFFDD0),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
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
            onTap: () {
              if (_gameState == QuizScreenState.playingQuestion) {
                setState(() {
                  _gameState = QuizScreenState.chooseLevel;
                });
              } else {
                Navigator.of(context).pop();
              }
            },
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
