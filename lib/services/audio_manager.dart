import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioManager extends ChangeNotifier with WidgetsBindingObserver {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  // Sound Effects Player Pool (No Background Music Player)
  final List<AudioPlayer> _sfxPool = [];
  int _sfxPoolIndex = 0;
  static const int _maxSfxPoolSize = 6;

  // Sound Effects & Vibration State (Default: SFX ON 70%, Vibration ON)
  bool _isSfxEnabled = true;
  double _sfxVolume = 0.70; // 70% Default
  bool _isVibrationEnabled = true;

  bool _isInitialized = false;
  bool _isPausedByAd = false;

  // Getters
  bool get isSfxEnabled => _isSfxEnabled;
  double get sfxVolume => _sfxVolume;
  bool get isVibrationEnabled => _isVibrationEnabled;
  bool get isInitialized => _isInitialized;

  // SharedPreferences Keys
  static const String keySfxEnabled = 'audio_sfx_enabled';
  static const String keySfxVolume = 'audio_sfx_volume';
  static const String keyVibrationEnabled = 'audio_vibration_enabled';

  // Initialize Sound System
  Future<void> init() async {
    if (_isInitialized) return;

    WidgetsBinding.instance.addObserver(this);

    // Initialize SFX Pool for zero-latency sound effects
    for (int i = 0; i < _maxSfxPoolSize; i++) {
      final player = AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      _sfxPool.add(player);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      _isSfxEnabled = prefs.getBool(keySfxEnabled) ?? true;
      _sfxVolume = prefs.getDouble(keySfxVolume) ?? 0.70;
      _isVibrationEnabled = prefs.getBool(keyVibrationEnabled) ?? true;
    } catch (e) {
      debugPrint('Error loading SFX prefs: $e');
    }

    _isInitialized = true;
    notifyListeners();
  }

  // Ad Lifecycle Hooks
  void pauseForAd() {
    _isPausedByAd = true;
    for (final player in _sfxPool) {
      try {
        player.pause();
      } catch (_) {}
    }
  }

  void resumeAfterAd() {
    _isPausedByAd = false;
  }

  // Core SFX Player Call
  Future<void> playSfx(String assetPath, {double volumeScale = 1.0}) async {
    if (!_isInitialized || !_isSfxEnabled || _isPausedByAd) return;

    try {
      final player = _sfxPool[_sfxPoolIndex];
      _sfxPoolIndex = (_sfxPoolIndex + 1) % _maxSfxPoolSize;

      final double targetVolume = (_sfxVolume * volumeScale).clamp(0.0, 1.0);
      await player.setVolume(targetVolume);
      await player.stop();
      await player.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('Error playing SFX $assetPath: $e');
    }
  }

  // --- UI Sound Effects ---
  void playButtonClick() => playSfx('audio/ui/button_click.wav', volumeScale: 0.8);
  void playPopupOpen() => playSfx('audio/ui/popup_open.wav', volumeScale: 0.9);
  void playPopupClose() => playSfx('audio/ui/popup_close.wav', volumeScale: 0.7);

  // --- Coin & Reward Sound Effects ---
  void playCoinCollect() => playSfx('audio/coins/coin_collect.wav', volumeScale: 1.0);
  void playCoinAdd() => playSfx('audio/coins/coin_add.wav', volumeScale: 0.9);
  void playWinFanfare() => playSfx('audio/coins/win_fanfare.wav', volumeScale: 1.0);

  // --- Card Game Sound Effects ---
  void playCardDeal() => playSfx('audio/cards/card_deal.wav', volumeScale: 0.8);
  void playCardFlip() => playSfx('audio/cards/card_flip.wav', volumeScale: 0.7);

  // --- Spin Wheel Sound Effects ---
  void playSpinButton() => playSfx('audio/spin/spin_button.wav', volumeScale: 0.9);
  void playWheelTick() => playSfx('audio/spin/wheel_tick.wav', volumeScale: 0.6);
  void playWheelWin() => playSfx('audio/spin/wheel_win.wav', volumeScale: 1.0);

  // --- Jackpot Sound Effects ---
  void playJackpotWin() => playSfx('audio/jackpot/jackpot_win.wav', volumeScale: 1.0);
  void playReelStop() => playSfx('audio/jackpot/reel_stop.wav', volumeScale: 0.6);

  // --- Aviator Sound Effects ---
  void playAviatorTakeoff() => playSfx('audio/aviator/aviator_takeoff.wav', volumeScale: 0.9);
  void playAviatorCrash() => playSfx('audio/aviator/aviator_crash.wav', volumeScale: 1.0);

  // --- Math Quiz Sound Effects ---
  void playMathCorrect() => playSfx('audio/quiz/math_correct.wav', volumeScale: 0.9);
  void playMathWrong() => playSfx('audio/quiz/math_wrong.wav', volumeScale: 0.9);

  // --- Color Block Sound Effects ---
  void playBlockPlace() => playSfx('audio/color_block/block_place.wav', volumeScale: 0.8);
  void playLineClear() => playSfx('audio/color_block/line_clear.wav', volumeScale: 1.0);

  // --- Scratch Card Sound Effects ---
  void playScratchSound() => playSfx('audio/scratch/scratch_sound.wav', volumeScale: 0.8);

  // --- Haptic Vibration Helpers ---
  void vibrateLight() {
    if (_isVibrationEnabled) HapticFeedback.lightImpact();
  }

  void vibrateMedium() {
    if (_isVibrationEnabled) HapticFeedback.mediumImpact();
  }

  void vibrateHeavy() {
    if (_isVibrationEnabled) HapticFeedback.heavyImpact();
  }

  // --- Settings Persistence & Updates ---
  Future<void> setSfxEnabled(bool enabled) async {
    _isSfxEnabled = enabled;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keySfxEnabled, _isSfxEnabled);
    } catch (_) {}
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(keySfxVolume, _sfxVolume);
    } catch (_) {}
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    _isVibrationEnabled = enabled;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyVibrationEnabled, _isVibrationEnabled);
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final player in _sfxPool) {
      player.dispose();
    }
    super.dispose();
  }
}
