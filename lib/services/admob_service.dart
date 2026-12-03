import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'audio_manager.dart';

class AdMobService {
  static final AdMobService _instance = AdMobService._internal();
  factory AdMobService() => _instance;
  AdMobService._internal();

  // Official Production AdMob Ad Unit IDs
  static const String appOpenAdUnitId =
      'ca-app-pub-2420927493807937/4982301614';
  static const String interstitialAdUnitId =
      'ca-app-pub-2420927493807937/7268719456';
  static const String rewardedAdUnitId =
      'ca-app-pub-2420927493807937/5719834064';
  static const String bannerAdUnitId =
      'ca-app-pub-2420927493807937/2007372657';
  static const String nativeAdUnitId =
      'ca-app-pub-2420927493807937/7009699158';

  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadTime;
  bool _isLoadingAppOpen = false;

  InterstitialAd? _interstitialAd;
  bool _isLoadingInterstitial = false;

  RewardedAd? _rewardedAd;
  bool _isLoadingRewarded = false;

  bool _isShowingAd = false;
  bool _isInitialized = false;
  DateTime? _lastFullscreenAdClosedTime;

  bool get isShowingAd => _isShowingAd;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      loadAppOpenAd();
      loadInterstitialAd();
      loadRewardedAd();
    } catch (e) {
      debugPrint('AdMob initialization error: $e');
    }
  }

  // Helper method to enforce Vertical Portrait orientation for ALL ad displays
  Future<void> _enforcePortraitForAd() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    await Future.delayed(const Duration(milliseconds: 60));
  }

  static const int appOpenCooldownSeconds = 60; // 60-second central policy-safe cooldown

  // --- App Open Ads Policy-Safe Central Controller ---
  void loadAppOpenAd() {
    if (_appOpenAd != null || _isLoadingAppOpen) return;
    _isLoadingAppOpen = true;

    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _appOpenLoadTime = DateTime.now();
          _isLoadingAppOpen = false;
          debugPrint('AppOpenAd loaded successfully');
        },
        onAdFailedToLoad: (error) {
          debugPrint('AppOpenAd failed to load: $error');
          _appOpenAd = null;
          _appOpenLoadTime = null;
          _isLoadingAppOpen = false;
        },
      ),
    );
  }

  bool _isAppOpenAdAvailable() {
    if (_appOpenAd == null || _appOpenLoadTime == null) return false;
    return DateTime.now().difference(_appOpenLoadTime!).inHours < 4;
  }

  /// Centralized Google Policy-Safe Placement Trigger for App Open Ads
  /// Supported Placements: 'App Launch', 'Game Zone Entry', 'Casino Shop Entry', 'Rewards Area Entry'
  bool showAppOpenAdForPlacement(String placementName, {VoidCallback? onDismissed}) {
    if (_isShowingAd) {
      debugPrint('AppOpenAd skipped for $placementName: Another ad is currently active.');
      onDismissed?.call();
      return false;
    }

    // Frequency & Cooldown Protection: Minimum 60-second interval between App Open Ads
    if (_lastFullscreenAdClosedTime != null &&
        DateTime.now().difference(_lastFullscreenAdClosedTime!).inSeconds < appOpenCooldownSeconds) {
      debugPrint('AppOpenAd skipped for $placementName: Active 60s policy cooldown.');
      onDismissed?.call();
      return false;
    }

    if (!_isAppOpenAdAvailable()) {
      debugPrint('AppOpenAd not ready for $placementName. Preloading...');
      loadAppOpenAd();
      onDismissed?.call();
      return false;
    }

    debugPrint('AppOpenAd showing for placement: $placementName');
    showAppOpenAdIfAvailable(onDismissed: onDismissed);
    return true;
  }

  // Dedicated Launch Sequence Helper: Waits up to 3.5s for initial App Open Ad load at app launch
  Future<void> showAppOpenAdOnLaunch({required VoidCallback onDismissed}) async {
    if (_isShowingAd) {
      onDismissed();
      return;
    }

    await _enforcePortraitForAd();

    // If ad is not ready yet at startup, poll/wait up to 3.5 seconds
    if (!_isAppOpenAdAvailable()) {
      loadAppOpenAd();
      int waitedMs = 0;
      while (!_isAppOpenAdAvailable() && waitedMs < 3500) {
        await Future.delayed(const Duration(milliseconds: 250));
        waitedMs += 250;
      }
    }

    if (_isAppOpenAdAvailable()) {
      showAppOpenAdForPlacement('App Launch', onDismissed: onDismissed);
    } else {
      onDismissed();
    }
  }

  void showAppOpenAdIfAvailable({VoidCallback? onDismissed}) async {
    if (_isShowingAd) {
      onDismissed?.call();
      return;
    }

    // Cooldown check: Do not show App Open Ad if a fullscreen ad closed less than 60 seconds ago
    if (_lastFullscreenAdClosedTime != null &&
        DateTime.now().difference(_lastFullscreenAdClosedTime!).inSeconds < appOpenCooldownSeconds) {
      onDismissed?.call();
      return;
    }

    if (!_isAppOpenAdAvailable()) {
      loadAppOpenAd();
      onDismissed?.call();
      return;
    }

    await _enforcePortraitForAd();

    _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _isShowingAd = true;
        AudioManager().pauseForAd();
      },
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAd = false;
        _lastFullscreenAdClosedTime = DateTime.now();
        ad.dispose();
        _appOpenAd = null;
        _appOpenLoadTime = null;
        loadAppOpenAd();
        AudioManager().resumeAfterAd();
        onDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingAd = false;
        ad.dispose();
        _appOpenAd = null;
        _appOpenLoadTime = null;
        loadAppOpenAd();
        AudioManager().resumeAfterAd();
        onDismissed?.call();
      },
    );

    _appOpenAd!.show();
  }

  // --- Interstitial Ads ---
  void loadInterstitialAd() {
    if (_interstitialAd != null || _isLoadingInterstitial) return;
    _isLoadingInterstitial = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoadingInterstitial = false;
          debugPrint('InterstitialAd loaded successfully');
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
          _interstitialAd = null;
          _isLoadingInterstitial = false;
        },
      ),
    );
  }

  void showInterstitialAd({
    required VoidCallback onDismissed,
    bool isLandscape = false,
  }) async {
    if (_isShowingAd) {
      onDismissed();
      return;
    }

    // Frequency Protection: Prevent accidental rapid double-triggering (< 1 sec)
    if (_lastFullscreenAdClosedTime != null &&
        DateTime.now().difference(_lastFullscreenAdClosedTime!).inSeconds < 1) {
      onDismissed();
      return;
    }

    if (_interstitialAd == null) {
      loadInterstitialAd();
      onDismissed();
      return;
    }

    // STRICT REQUIREMENT: ALL ADS ACROSS THE GAME MUST ALWAYS OPEN IN VERTICAL PORTRAIT MODE
    await _enforcePortraitForAd();

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _isShowingAd = true;
        AudioManager().pauseForAd();
      },
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAd = false;
        _lastFullscreenAdClosedTime = DateTime.now();
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();
        AudioManager().resumeAfterAd();
        onDismissed();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingAd = false;
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();
        AudioManager().resumeAfterAd();
        onDismissed();
      },
    );

    _interstitialAd!.show();
  }

  // --- Rewarded Ads ---
  void loadRewardedAd() {
    if (_rewardedAd != null || _isLoadingRewarded) return;
    _isLoadingRewarded = true;

    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoadingRewarded = false;
          debugPrint('RewardedAd loaded successfully');
        },
        onAdFailedToLoad: (error) {
          debugPrint('RewardedAd failed to load: $error');
          _rewardedAd = null;
          _isLoadingRewarded = false;
        },
      ),
    );
  }

  void showRewardedAd({
    required Function(int amount) onRewardEarned,
    VoidCallback? onDismissed,
    bool isLandscape = false,
  }) async {
    if (_isShowingAd) {
      onDismissed?.call();
      return;
    }

    if (_rewardedAd == null) {
      loadRewardedAd();
      onDismissed?.call();
      return;
    }

    // STRICT REQUIREMENT: ALL ADS ACROSS THE GAME MUST ALWAYS OPEN IN VERTICAL PORTRAIT MODE
    await _enforcePortraitForAd();

    bool hasEarnedReward = false;

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _isShowingAd = true;
        AudioManager().pauseForAd();
      },
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAd = false;
        _lastFullscreenAdClosedTime = DateTime.now();
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
        AudioManager().resumeAfterAd();
        if (!hasEarnedReward) {
          onDismissed?.call();
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingAd = false;
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
        AudioManager().resumeAfterAd();
        if (!hasEarnedReward) {
          onDismissed?.call();
        }
      },
    );

    _rewardedAd!.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        hasEarnedReward = true;
        onRewardEarned(reward.amount.toInt() > 0 ? reward.amount.toInt() : 1);
        onDismissed?.call();
      },
    );
  }
}

// Reusable AdMob Banner Widget
class AdMobBannerWidget extends StatefulWidget {
  final AdSize adSize;
  const AdMobBannerWidget({
    super.key,
    this.adSize = AdSize.banner,
  });

  @override
  State<AdMobBannerWidget> createState() => _AdMobBannerWidgetState();
}

class _AdMobBannerWidgetState extends State<AdMobBannerWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: AdMobService.bannerAdUnitId,
      size: widget.adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isAdLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd failed to load: $error');
          ad.dispose();
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
              _bannerAd = null;
            });
          }
        },
      ),
    );

    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      alignment: Alignment.center,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

// Reusable AdMob Native Advanced Widget
class AdMobNativeWidget extends StatefulWidget {
  final double height;
  const AdMobNativeWidget({
    super.key,
    this.height = 100,
  });

  @override
  State<AdMobNativeWidget> createState() => _AdMobNativeWidgetState();
}

class _AdMobNativeWidgetState extends State<AdMobNativeWidget> {
  NativeAd? _nativeAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadNativeAd();
  }

  void _loadNativeAd() {
    _nativeAd = NativeAd(
      adUnitId: AdMobService.nativeAdUnitId,
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isAdLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('NativeAd failed to load: $error');
          ad.dispose();
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
              _nativeAd = null;
            });
          }
        },
      ),
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: const Color(0xFF142036),
        cornerRadius: 16.0,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFF040E0A),
          backgroundColor: const Color(0xFFFFD700),
          style: NativeTemplateFontStyle.bold,
          size: 12.0,
        ),
      ),
    );

    _nativeAd?.load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdLoaded || _nativeAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      height: widget.height,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      alignment: Alignment.center,
      child: AdWidget(ad: _nativeAd!),
    );
  }
}
