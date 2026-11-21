import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admob_service.dart';
import '../services/audio_manager.dart';
import '../services/user_session_service.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

enum BlockColor {
  none,
  cyan,
  magenta,
  emerald,
  gold,
  orange,
  violet,
  crimson,
  blue,
}

class BlockShape {
  final List<List<int>> matrix; // 2D grid e.g. [[1,1],[1,1]]
  final BlockColor color;

  const BlockShape({
    required this.matrix,
    required this.color,
  });

  int get rows => matrix.length;
  int get cols => matrix[0].length;

  static List<BlockShape> get allShapes => const [
        // 1x1 Single
        BlockShape(matrix: [[1]], color: BlockColor.gold),
        // 2x1 Horizontal
        BlockShape(matrix: [[1, 1]], color: BlockColor.cyan),
        // 1x2 Vertical
        BlockShape(matrix: [[1], [1]], color: BlockColor.magenta),
        // 2x2 Square
        BlockShape(
          matrix: [
            [1, 1],
            [1, 1]
          ],
          color: BlockColor.emerald,
        ),
        // 3x1 Line Horizontal
        BlockShape(matrix: [[1, 1, 1]], color: BlockColor.orange),
        // 1x3 Line Vertical
        BlockShape(
          matrix: [
            [1],
            [1],
            [1]
          ],
          color: BlockColor.violet,
        ),
        // 1x4 Line Vertical
        BlockShape(
          matrix: [
            [1],
            [1],
            [1],
            [1]
          ],
          color: BlockColor.cyan,
        ),
        // L-Shape
        BlockShape(
          matrix: [
            [1, 0],
            [1, 1]
          ],
          color: BlockColor.crimson,
        ),
        // Reverse L-Shape
        BlockShape(
          matrix: [
            [0, 1],
            [1, 1]
          ],
          color: BlockColor.gold,
        ),
        // T-Shape
        BlockShape(
          matrix: [
            [1, 1, 1],
            [0, 1, 0]
          ],
          color: BlockColor.blue,
        ),
      ];
}

class ColorBlockScreen extends StatefulWidget {
  const ColorBlockScreen({super.key});

  @override
  State<ColorBlockScreen> createState() => _ColorBlockScreenState();
}

class _ColorBlockScreenState extends State<ColorBlockScreen>
    with TickerProviderStateMixin {
  final UserSessionService _session = UserSessionService();
  final Random _random = Random();

  // Play Button Pulse Animation
  late AnimationController _playPulseController;
  late Animation<double> _playPulseAnimation;
  late Animation<double> _playGlowAnimation;
  double _playButtonPressScale = 1.0;

  // 10x10 Board Grid
  late List<List<BlockColor>> _board;
  final int _gridSize = 10;

  // Active Falling Block State
  BlockShape? _activeFallingShape;
  int _activeRow = 0;
  int _activeCol = 3;
  Timer? _fallTimer;

  // Drag Hover State
  int? _hoverRow;
  int? _hoverCol;
  BlockShape? _hoverShape;

  // Gameplay State
  bool _isPlaying = false;
  bool _isProcessingDailyAd = false;
  bool _isProcessingGameOverAd = false;
  int _currentScore = 0;
  int _bestScore = 2400;
  int _currentLevel = 1;
  int _targetScore = 500;
  int _completedRoundsCount = 0;
  int _clearedLinesTotal = 0;

  // Tray Shapes (3 Preview Pieces)
  final List<BlockShape?> _trayShapes = [null, null, null];
  int? _selectedTrayIndex;

  final GlobalKey _gridKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _session.init();
    _session.addListener(_onSessionUpdate);

    // Enforce Portrait orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Play Button Continuous Pulse & Bounce Animation
    _playPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _playPulseAnimation = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(
        parent: _playPulseController,
        curve: Curves.easeInOut,
      ),
    );

    _playGlowAnimation = Tween<double>(begin: 0.4, end: 0.95).animate(
      CurvedAnimation(
        parent: _playPulseController,
        curve: Curves.easeInOut,
      ),
    );

    _resetBoardState(resetLevel: true);
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _fallTimer?.cancel();
    _playPulseController.dispose();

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

  // Color Mapping for HD 3D Glossy Blocks
  Color _getBlockColor(BlockColor color) {
    switch (color) {
      case BlockColor.none:
        return const Color(0xFF230836);
      case BlockColor.cyan:
        return const Color(0xFF00E5FF);
      case BlockColor.magenta:
        return const Color(0xFFFF007F);
      case BlockColor.emerald:
        return const Color(0xFF00E676);
      case BlockColor.gold:
        return const Color(0xFFFFD700);
      case BlockColor.orange:
        return const Color(0xFFFF9100);
      case BlockColor.violet:
        return const Color(0xFFD500F9);
      case BlockColor.crimson:
        return const Color(0xFFFF1744);
      case BlockColor.blue:
        return const Color(0xFF2979FF);
    }
  }

  // Reset Board State
  void _resetBoardState({bool resetLevel = false}) {
    _fallTimer?.cancel();
    if (resetLevel) {
      _currentLevel = 1;
      _targetScore = 500;
    }

    _board = List.generate(
      _gridSize,
      (_) => List.generate(_gridSize, (_) => BlockColor.none),
    );

    _currentScore = 0;
    _activeFallingShape = null;
    _selectedTrayIndex = null;
    _hoverRow = null;
    _hoverCol = null;
    _hoverShape = null;

    _generateNewTrayShapes();
  }

  // Generate 3 New Tray Shapes
  void _generateNewTrayShapes() {
    final shapes = BlockShape.allShapes;
    for (int i = 0; i < 3; i++) {
      _trayShapes[i] = shapes[_random.nextInt(shapes.length)];
    }
  }

  // Start Gameplay Round & Launch Falling Loop
  void _handlePlayButtonTap() async {
    HapticFeedback.lightImpact();

    // Button tap animation
    setState(() {
      _playButtonPressScale = 0.88;
    });
    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() {
      _playButtonPressScale = 1.0;
      _isPlaying = true;
    });

    _resetBoardState(resetLevel: false);
    _spawnFallingPiece();
    _startFallTimer();

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF2C0A42),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFFFD700), width: 1.8),
        ),
        content: const Row(
          children: [
            Icon(Icons.touch_app_rounded, color: Color(0xFFFFD700)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Swipe/Drag left-right to steer falling blocks! Swipe down to drop!',
                style: TextStyle(
                  color: Color(0xFFFFFDD0),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Periodic Falling Timer Loop
  void _startFallTimer() {
    _fallTimer?.cancel();
    _fallTimer = Timer.periodic(const Duration(milliseconds: 550), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _tickFallingPiece();
    });
  }

  // Spawn New Falling Piece at Top
  void _spawnFallingPiece() {
    if (!_isPlaying) return;

    // Pick shape from tray or random shape pool
    final shapes = BlockShape.allShapes;
    _activeFallingShape = shapes[_random.nextInt(shapes.length)];

    _activeRow = 0;
    _activeCol = (_gridSize - _activeFallingShape!.cols) ~/ 2;

    // Collision check on spawn at top (Game Over)
    if (!_canPlaceShapeAt(_activeFallingShape!, _activeRow, _activeCol)) {
      _fallTimer?.cancel();
      _handleGameOver();
    }
  }

  // Falling Tick Callback
  void _tickFallingPiece() {
    if (!_isPlaying || _activeFallingShape == null) return;

    if (_canPlaceShapeAt(_activeFallingShape!, _activeRow + 1, _activeCol)) {
      setState(() {
        _activeRow++;
      });
    } else {
      // Lock falling piece onto board grid
      _lockActivePiece();
    }
  }

  // Move Active Falling Piece Left or Right
  void _moveActivePiece(int deltaCol) {
    if (!_isPlaying || _activeFallingShape == null) return;
    final int newCol = _activeCol + deltaCol;
    if (_canPlaceShapeAt(_activeFallingShape!, _activeRow, newCol)) {
      setState(() {
        _activeCol = newCol;
      });
    }
  }

  // Instant Fast Drop Active Falling Piece
  void _dropActivePiece() {
    if (!_isPlaying || _activeFallingShape == null) return;

    while (_canPlaceShapeAt(_activeFallingShape!, _activeRow + 1, _activeCol)) {
      _activeRow++;
    }
    _lockActivePiece();
  }

  // Lock Falling Piece onto Board
  void _lockActivePiece() {
    if (_activeFallingShape == null) return;

    AudioManager().vibrateMedium();
    AudioManager().playCardDeal();

    setState(() {
      int blocksCount = 0;
      for (int r = 0; r < _activeFallingShape!.rows; r++) {
        for (int c = 0; c < _activeFallingShape!.cols; c++) {
          if (_activeFallingShape!.matrix[r][c] == 1) {
            _board[_activeRow + r][_activeCol + c] = _activeFallingShape!.color;
            blocksCount++;
          }
        }
      }

      _currentScore += blocksCount * 10;
      _activeFallingShape = null;

      // Clear full lines
      _clearFullLines();

      if (_currentScore > _bestScore) {
        _bestScore = _currentScore;
      }

      // Check level completion
      if (_currentScore >= _targetScore) {
        _fallTimer?.cancel();
        _handleLevelComplete();
        return;
      }

      // Spawn next falling piece
      _spawnFallingPiece();
    });
  }

  // Check if shape can fit at (r, c)
  bool _canPlaceShapeAt(BlockShape shape, int startRow, int startCol) {
    if (startRow + shape.rows > _gridSize ||
        startCol + shape.cols > _gridSize ||
        startCol < 0 ||
        startRow < 0) {
      return false;
    }

    for (int r = 0; r < shape.rows; r++) {
      for (int c = 0; c < shape.cols; c++) {
        if (shape.matrix[r][c] == 1) {
          if (_board[startRow + r][startCol + c] != BlockColor.none) {
            return false;
          }
        }
      }
    }
    return true;
  }

  // Place Block from Tray
  void _placeTrayShapeAt(int trayIndex, int targetRow, int targetCol) {
    final shape = _trayShapes[trayIndex];
    if (shape == null) return;

    if (!_canPlaceShapeAt(shape, targetRow, targetCol)) {
      HapticFeedback.vibrate();
      return;
    }

    HapticFeedback.mediumImpact();

    setState(() {
      int blocksPlacedCount = 0;
      for (int r = 0; r < shape.rows; r++) {
        for (int c = 0; c < shape.cols; c++) {
          if (shape.matrix[r][c] == 1) {
            _board[targetRow + r][targetCol + c] = shape.color;
            blocksPlacedCount++;
          }
        }
      }

      _currentScore += blocksPlacedCount * 10;
      _trayShapes[trayIndex] = null;
      _selectedTrayIndex = null;
      _hoverRow = null;
      _hoverCol = null;
      _hoverShape = null;

      _clearFullLines();

      if (_currentScore > _bestScore) {
        _bestScore = _currentScore;
      }

      if (_currentScore >= _targetScore) {
        _fallTimer?.cancel();
        _handleLevelComplete();
        return;
      }

      if (_trayShapes.every((s) => s == null)) {
        _generateNewTrayShapes();
      }
    });
  }

  // Clear Full Lines & Award Points
  void _clearFullLines() {
    final List<int> fullRows = [];
    final List<int> fullCols = [];

    for (int r = 0; r < _gridSize; r++) {
      if (_board[r].every((cell) => cell != BlockColor.none)) {
        fullRows.add(r);
      }
    }

    for (int c = 0; c < _gridSize; c++) {
      bool isFull = true;
      for (int r = 0; r < _gridSize; r++) {
        if (_board[r][c] == BlockColor.none) {
          isFull = false;
          break;
        }
      }
      if (isFull) fullCols.add(c);
    }

    for (final r in fullRows) {
      for (int c = 0; c < _gridSize; c++) {
        _board[r][c] = BlockColor.none;
      }
    }

    for (final c in fullCols) {
      for (int r = 0; r < _gridSize; r++) {
        _board[r][c] = BlockColor.none;
      }
    }

    final int linesCleared = fullRows.length + fullCols.length;
    if (linesCleared > 0) {
      _clearedLinesTotal += linesCleared;
      _currentScore += linesCleared * 100 + (linesCleared > 1 ? linesCleared * 50 : 0);
      AudioManager().vibrateHeavy();
      AudioManager().playWinFanfare();

      if (_clearedLinesTotal > 0 && _clearedLinesTotal % 5 == 0) {
        Future.microtask(() => _showFreeCoinsPopupModal());
      }
    }
  }

  // Level Complete Modal
  void _handleLevelComplete() async {
    _completedRoundsCount++;
    final int rewardCoins = 100 + (_currentLevel * 50);
    await _session.addCoins(rewardCoins);

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 320,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38081C), Color(0xFF1E040E)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD700), width: 2.8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/Colour Block Crown Logo.png',
                  height: 64,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      'assets/images/Color Block Game Logo.png',
                      height: 64,
                      fit: BoxFit.contain,
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'LEVEL $_currentLevel COMPLETE!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD700),
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/Glossy Gold Coin Stacks with Stars.png',
                      width: 32,
                      height: 32,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+$rewardCoins Coins',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 170,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      AdMobService().showInterstitialAd(
                        onDismissed: () {
                          _advanceNextLevel();
                        },
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD700),
                      foregroundColor: const Color(0xFF1B0E07),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 6,
                    ),
                    child: const Text(
                      'NEXT LEVEL',
                      style: TextStyle(
                        fontSize: 16,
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

  void _advanceNextLevel() {
    setState(() {
      _currentLevel++;
      _targetScore += 500;
      _resetBoardState();
      _isPlaying = true;
    });

    _spawnFallingPiece();
    _startFallTimer();

    if (_completedRoundsCount % 2 == 0) {
      _showFreeCoinsPopupModal();
    }
  }

  // Free Coins Popup Modal
  void _showFreeCoinsPopupModal() {
    bool isClaimed = false;
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setModalState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                width: 320,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B0B5E), Color(0xFF1F0433)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: const Color(0xFFFFD700), width: 3.0),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.55),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/Glossy Gold Coin Stacks with Stars.png',
                      width: 80,
                      height: 80,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'FREE COINS BONUS!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD700),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Claim 150 Free Bonus Coins Now!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFFFFDD0),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: isClaimed
                              ? null
                              : () async {
                                  setModalState(() {
                                    isClaimed = true;
                                  });
                                  await _session.addCoins(150);
                                  if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                  }
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        backgroundColor: const Color(0xFF1E381E),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          side: const BorderSide(
                                            color: Color(0xFF00E676),
                                            width: 1.5,
                                          ),
                                        ),
                                        content: const Text(
                                          '150 Free Coins Claimed! 🪙✨',
                                          style: TextStyle(
                                            color: Color(0xFFFFFDD0),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFD700),
                            foregroundColor: const Color(0xFF1B0E07),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 5,
                          ),
                          child: const Text(
                            'COLLECT 150',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: isClaimed
                              ? null
                              : () {
                                  AdMobService().showRewardedAd(
                                    onRewardEarned: (amount) async {
                                      setModalState(() {
                                        isClaimed = true;
                                      });
                                      await _session.addCoins(300);
                                      if (dialogContext.mounted) {
                                        Navigator.of(dialogContext).pop();
                                      }
                                      if (mounted) {
                                        messenger.showSnackBar(
                                          SnackBar(
                                            backgroundColor:
                                                const Color(0xFF1E381E),
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              side: const BorderSide(
                                                color: Color(0xFF00E676),
                                                width: 1.5,
                                              ),
                                            ),
                                            content: const Text(
                                              '300 Double Coins Claimed! 🎬🪙✨',
                                              style: TextStyle(
                                                color: Color(0xFFFFFDD0),
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00E676),
                            foregroundColor: const Color(0xFF1B0E07),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 5,
                          ),
                          child: const Text(
                            'DOUBLE (300)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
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
      },
    );
  }

  // Daily Bonus Dialog (Using Original Gift PNG & Rewarded Test Ad)
  void _handleDailyBonus() {
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2C0A42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFFFD700), width: 2.2),
          ),
          title: Row(
            children: [
              Image.asset(
                'assets/images/daily_bonus_gift.png',
                width: 32,
                height: 32,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(
                    'assets/images/Daily Bonus Gift Badge.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                  );
                },
              ),
              const SizedBox(width: 10),
              const Text(
                'DAILY BONUS',
                style: TextStyle(
                  color: Color(0xFFFFFDD0),
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/daily_bonus_gift.png',
                width: 72,
                height: 72,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(
                    'assets/images/Daily Bonus Gift Badge.png',
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                  );
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Claim your Daily Bonus of 150 Free Coins!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFFFE082), fontSize: 14),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                if (_isProcessingDailyAd) return;
                Navigator.of(dialogContext).pop();

                setState(() {
                  _isProcessingDailyAd = true;
                });

                AdMobService().showRewardedAd(
                  onRewardEarned: (amount) async {
                    await _session.addCoins(150);
                    if (mounted) {
                      messenger.clearSnackBars();
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF1E381E),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                              color: Color(0xFF00E676),
                              width: 1.5,
                            ),
                          ),
                          content: const Text(
                            '150 Daily Bonus Coins Claimed! 🎁✨',
                            style: TextStyle(
                              color: Color(0xFFFFFDD0),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }
                  },
                  onDismissed: () {
                    if (mounted) {
                      setState(() {
                        _isProcessingDailyAd = false;
                      });
                    }
                  },
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD700),
                foregroundColor: const Color(0xFF1B0E07),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'CLAIM 150 COINS',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }

  // Game Over Modal (Single Centered RESTART Button with Interstitial Test Ad in Portrait Mode)
  void _handleGameOver() {
    _fallTimer?.cancel();
    setState(() {
      _isPlaying = false;
      _isProcessingGameOverAd = false;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            width: 310,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4A1010), Color(0xFF2C0A0A)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.redAccent, width: 2.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.redAccent.withValues(alpha: 0.5),
                  blurRadius: 20,
                ),
              ],
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.sentiment_dissatisfied_rounded,
                    size: 56,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'GAME OVER!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.redAccent,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Final Score: $_currentScore',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFFDD0),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Single Centered RESTART Button (CONTINUE button completely removed)
                  SizedBox(
                    width: 170,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_isProcessingGameOverAd) return;
                        _isProcessingGameOverAd = true;

                        AdMobService().showInterstitialAd(
                          onDismissed: () {
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            _handlePlayButtonTap();
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700),
                        foregroundColor: const Color(0xFF1B0E07),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 6,
                      ),
                      child: const Text(
                        'RESTART',
                        style: TextStyle(
                          fontSize: 16,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B0E07),
      body: Stack(
        children: [
          // Premium Dark Purple Radial Background
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Color(0xFF3B0B5E),
                    Color(0xFF1A032B),
                    Color(0xFF0E0117),
                  ],
                  center: Alignment.center,
                  radius: 1.2,
                ),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double availableHeight = constraints.maxHeight;

                // Dynamic vertical spacing ratios based on available height
                final double topSpacing = (availableHeight * 0.005).clamp(2.0, 6.0);
                final double logoHeight = (availableHeight * 0.085).clamp(42.0, 70.0);
                final double sectionSpacing = (availableHeight * 0.008).clamp(3.0, 8.0);
                final double trayHeight = (availableHeight * 0.105).clamp(58.0, 78.0);
                final double bottomControlsHeight = (availableHeight * 0.08).clamp(44.0, 56.0);

                final Widget mainLayoutContent = Column(
                  children: [
                    // 1. Top Header Bar (Back, Balance, Settings)
                    _buildTopHeaderBar(),

                    SizedBox(height: topSpacing),

                    // 2. Responsive Color Block Logo Header
                    _buildLogoHeader(height: logoHeight),

                    SizedBox(height: sectionSpacing),

                    // 3. Prominent Stats Row (Level, Score, Target Panels)
                    _buildStatsPanelsRow(),

                    SizedBox(height: sectionSpacing),

                    // 4. Main 10x10 Grid Viewport Board with Falling Blocks & Drag Gesture
                    Expanded(
                      child: Center(
                        child: _build10x10GridBoard(),
                      ),
                    ),

                    SizedBox(height: sectionSpacing),

                    // 5. Bottom Tray Previews (3 Preview Block Shapes)
                    _buildBottomTrayPreviews(height: trayHeight),

                    SizedBox(height: sectionSpacing),

                    // 6. Bottom Controls Row with Original Animated PLAY & ORIGINAL DAILY BONUS PNG
                    _buildBottomControlsRow(height: bottomControlsHeight),

                    SizedBox(height: topSpacing),
                  ],
                );

                // Fallback ScrollView for extremely small screen heights (< 550px)
                if (availableHeight < 550) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      height: 600,
                      child: mainLayoutContent,
                    ),
                  );
                }

                return mainLayoutContent;
              },
            ),
          ),
        ],
      ),
    );
  }

  // 1. Top Header Bar
  Widget _buildTopHeaderBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          // Back Button
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(18),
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
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 4,
                  ),
                ],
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
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF2C0A42),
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
                  const SizedBox(width: 8),
                  Image.asset(
                    'assets/images/Glossy Green Plus Button with Gold Rim.png',
                    width: 20,
                    height: 20,
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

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
              'assets/images/Glossy Golden 3D Gear Icon.png',
              width: 38,
              height: 38,
            ),
          ),
        ],
      ),
    );
  }

  // 2. Responsive Color Block Logo Header
  Widget _buildLogoHeader({required double height}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Image.asset(
        'assets/images/Colour Block Crown Logo.png',
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset(
            'assets/images/Color Block Game Logo.png',
            height: height,
            fit: BoxFit.contain,
          );
        },
      ),
    );
  }

  // 3. Stats Panels Row (LEVEL | SCORE | TARGET)
  Widget _buildStatsPanelsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Expanded(
            child: _buildGlowingStatCard(
              'LEVEL',
              '$_currentLevel',
              const Color(0xFFFFD700),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildGlowingStatCard(
              'SCORE',
              '$_currentScore',
              const Color(0xFF00E676),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildGlowingStatCard(
              'TARGET',
              '$_targetScore',
              const Color(0xFF00E5FF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlowingStatCard(String title, String value, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF2C0A42),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700), width: 2.0),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.35),
            blurRadius: 8,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$title :',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: accentColor,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFFFDD0),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // 4. Main 10x10 Grid Viewport Board with Dynamic Available-Space Cell Calculation
  Widget _build10x10GridBoard() {
    return LayoutBuilder(
      builder: (context, boardConstraints) {
        final double availableW = boardConstraints.maxWidth - 20;
        final double availableH = boardConstraints.maxHeight - 20;
        final double rawCellSize = min(availableW / _gridSize, availableH / _gridSize);
        final double cellSize = rawCellSize.clamp(10.0, 32.0);

        return FittedBox(
          fit: BoxFit.scaleDown,
          child: GestureDetector(
            onHorizontalDragUpdate: (details) {
              if (details.delta.dx > 8) {
                _moveActivePiece(1);
              } else if (details.delta.dx < -8) {
                _moveActivePiece(-1);
              }
            },
            onVerticalDragUpdate: (details) {
              if (details.delta.dy > 12) {
                _dropActivePiece();
              }
            },
            child: DragTarget<int>(
              onWillAcceptWithDetails: (details) {
                final int trayIndex = details.data;
                final shape = _trayShapes[trayIndex];
                return shape != null && _isPlaying;
              },
              onMove: (details) {
                final int trayIndex = details.data;
                final shape = _trayShapes[trayIndex];
                if (shape == null) return;

                final RenderBox? renderBox =
                    _gridKey.currentContext?.findRenderObject() as RenderBox?;
                if (renderBox != null) {
                  final Offset localPos = renderBox.globalToLocal(details.offset);
                  final int c = (localPos.dx / cellSize).floor();
                  final int r = (localPos.dy / cellSize).floor();

                  if (r >= 0 &&
                      r < _gridSize &&
                      c >= 0 &&
                      c < _gridSize &&
                      (r != _hoverRow || c != _hoverCol)) {
                    setState(() {
                      _hoverRow = r;
                      _hoverCol = c;
                      _hoverShape = shape;
                    });
                  }
                }
              },
              onLeave: (data) {
                setState(() {
                  _hoverRow = null;
                  _hoverCol = null;
                  _hoverShape = null;
                });
              },
              onAcceptWithDetails: (details) {
                final int trayIndex = details.data;
                final shape = _trayShapes[trayIndex];
                if (shape == null) return;

                final RenderBox? renderBox =
                    _gridKey.currentContext?.findRenderObject() as RenderBox?;
                if (renderBox != null) {
                  final Offset localPos = renderBox.globalToLocal(details.offset);
                  final int c = (localPos.dx / cellSize).floor();
                  final int r = (localPos.dy / cellSize).floor();

                  if (r >= 0 && r < _gridSize && c >= 0 && c < _gridSize) {
                    _placeTrayShapeAt(trayIndex, r, c);
                  }
                }
              },
              builder: (context, candidateData, rejectedData) {
                return Container(
                  key: _gridKey,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B032A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFFD700), width: 2.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.9),
                        blurRadius: 10,
                      ),
                      BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                        blurRadius: 15,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_gridSize, (r) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_gridSize, (c) {
                          BlockColor cellColor = _board[r][c];
                          bool isFallingCell = false;
                          bool isFallingGlowTrail = false;

                          if (_isPlaying && _activeFallingShape != null) {
                            final shape = _activeFallingShape!;
                            final int relR = r - _activeRow;
                            final int relC = c - _activeCol;

                            if (relR >= 0 &&
                                relR < shape.rows &&
                                relC >= 0 &&
                                relC < shape.cols &&
                                shape.matrix[relR][relC] == 1) {
                              cellColor = shape.color;
                              isFallingCell = true;
                            }

                            if (r < _activeRow &&
                                c >= _activeCol &&
                                c < _activeCol + shape.cols) {
                              isFallingGlowTrail = true;
                            }
                          }

                          bool isHovered = false;
                          bool isValidHover = false;
                          if (_hoverShape != null &&
                              _hoverRow != null &&
                              _hoverCol != null) {
                            final shape = _hoverShape!;
                            final int relR = r - _hoverRow!;
                            final int relC = c - _hoverCol!;
                            if (relR >= 0 &&
                                relR < shape.rows &&
                                relC >= 0 &&
                                relC < shape.cols &&
                                shape.matrix[relR][relC] == 1) {
                              isHovered = true;
                              isValidHover = _canPlaceShapeAt(
                                shape,
                                _hoverRow!,
                                _hoverCol!,
                              );
                              if (isValidHover && cellColor == BlockColor.none) {
                                cellColor = shape.color;
                              }
                            }
                          }

                          return InkWell(
                            onTap: () {
                              if (_selectedTrayIndex != null) {
                                _placeTrayShapeAt(_selectedTrayIndex!, r, c);
                              }
                            },
                            child: Container(
                              width: cellSize - 0.8,
                              height: cellSize - 0.8,
                              margin: const EdgeInsets.all(0.4),
                              decoration: BoxDecoration(
                                color: isFallingGlowTrail
                                    ? const Color(0xFF00E5FF).withValues(alpha: 0.15)
                                    : (isHovered
                                        ? (isValidHover
                                            ? _getBlockColor(cellColor)
                                                .withValues(alpha: 0.75)
                                            : Colors.redAccent
                                                .withValues(alpha: 0.6))
                                        : _getBlockColor(cellColor)),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: isFallingCell
                                      ? const Color(0xFF00E5FF)
                                      : (isHovered
                                          ? (isValidHover
                                              ? const Color(0xFFFFD700)
                                              : Colors.red)
                                          : (cellColor == BlockColor.none
                                              ? const Color(0xFF3D125A)
                                              : Colors.white
                                                  .withValues(alpha: 0.8))),
                                  width: isFallingCell || isHovered
                                      ? 1.8
                                      : (cellColor == BlockColor.none ? 0.7 : 1.0),
                                ),
                                boxShadow: isFallingCell
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF00E5FF)
                                              .withValues(alpha: 0.8),
                                          blurRadius: 6,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : (cellColor != BlockColor.none
                                        ? [
                                            BoxShadow(
                                              color: _getBlockColor(cellColor)
                                                  .withValues(alpha: 0.6),
                                              blurRadius: 3,
                                            ),
                                          ]
                                        : null),
                              ),
                            ),
                          );
                        }),
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // 5. Bottom Tray Previews (3 Preview Block Shapes with Responsive Height)
  Widget _buildBottomTrayPreviews({required double height}) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(3, (index) {
          final shape = _trayShapes[index];
          final bool isSelected = _selectedTrayIndex == index;

          if (shape == null) {
            return Container(
              width: 84,
              height: height - 6,
              decoration: BoxDecoration(
                color: const Color(0xFF1B032A).withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                  width: 1.2,
                ),
              ),
            );
          }

          final Widget trayItemWidget = InkWell(
            onTap: () {
              setState(() {
                _selectedTrayIndex = isSelected ? null : index;
              });
            },
            child: Container(
              width: 84,
              height: height - 6,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF4A1026)
                    : const Color(0xFF2C0A42),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFFFD700)
                      : const Color(0xFFFFD700).withValues(alpha: 0.75),
                  width: isSelected ? 2.2 : 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? const Color(0xFFFFD700).withValues(alpha: 0.4)
                        : Colors.black.withValues(alpha: 0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Center(
                child: _buildShapeMatrixPreview(shape, scaleCellSize: 11.5),
              ),
            ),
          );

          return Draggable<int>(
            data: index,
            feedback: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C0A42).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFD700), width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: _buildShapeMatrixPreview(shape, scaleCellSize: 18.0),
              ),
            ),
            childWhenDragging: Opacity(
              opacity: 0.3,
              child: trayItemWidget,
            ),
            child: trayItemWidget,
          );
        }),
      ),
    );
  }

  Widget _buildShapeMatrixPreview(BlockShape shape, {required double scaleCellSize}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(shape.rows, (r) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(shape.cols, (c) {
            final isFilled = shape.matrix[r][c] == 1;
            return Container(
              width: scaleCellSize,
              height: scaleCellSize,
              margin: const EdgeInsets.all(0.8),
              decoration: BoxDecoration(
                color: isFilled
                    ? _getBlockColor(shape.color)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(2.5),
                border: isFilled
                    ? Border.all(
                        color: Colors.white.withValues(alpha: 0.8),
                        width: 0.8,
                      )
                    : null,
                boxShadow: isFilled
                    ? [
                        BoxShadow(
                          color: _getBlockColor(shape.color).withValues(alpha: 0.5),
                          blurRadius: 2.5,
                        ),
                      ]
                    : null,
              ),
            );
          }),
        );
      }),
    );
  }

  // 6. Responsive Bottom Controls Row (Best Score | Animated PLAY PNG | DAILY BONUS Gift PNG)
  Widget _buildBottomControlsRow({required double height}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            // Best Score Panel (Left)
            Expanded(
              flex: 3,
              child: Container(
                height: height,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C0A42),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/Glossy Golden Trophy Laurel Badge.png',
                      width: 24,
                      height: 24,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.emoji_events_rounded,
                          color: Color(0xFFFFD700),
                          size: 22,
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'BEST SCORE',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFFD700),
                                letterSpacing: 0.8,
                              ),
                            ),
                            Text(
                              '$_bestScore',
                              style: const TextStyle(
                                fontSize: 13,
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
              ),
            ),

            const SizedBox(width: 6),

            // Center Animated ORIGINAL PLAY BUTTON PNG
            Expanded(
              flex: 4,
              child: ScaleTransition(
                scale: _playPulseAnimation,
                child: AnimatedScale(
                  scale: _playButtonPressScale,
                  duration: const Duration(milliseconds: 100),
                  child: InkWell(
                    onTap: _handlePlayButtonTap,
                    borderRadius: BorderRadius.circular(24),
                    child: AnimatedBuilder(
                      animation: _playGlowAnimation,
                      builder: (context, child) {
                        return Container(
                          height: height,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00E676)
                                    .withValues(alpha: _playGlowAnimation.value),
                                blurRadius: 14,
                                spreadRadius: 1.5,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/images/color_block_play_button.png',
                            height: height,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/images/Glossy Gold-Rimmed Green Play Button.png',
                                height: height,
                                fit: BoxFit.contain,
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 6),

            // Daily Bonus Button with ORIGINAL PNG GIFT BADGE (Right)
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: _handleDailyBonus,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: height,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8A0F60), Color(0xFF4A0A36)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.35),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/daily_bonus_gift.png',
                          width: 22,
                          height: 22,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'assets/images/Daily Bonus Gift Badge.png',
                              width: 22,
                              height: 22,
                              fit: BoxFit.contain,
                            );
                          },
                        ),
                        const SizedBox(height: 1),
                        const Text(
                          'DAILY BONUS',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFFDD0),
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
