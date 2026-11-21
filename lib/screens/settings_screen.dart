import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/audio_manager.dart';
import '../services/user_session_service.dart';
import 'shop_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final UserSessionService _session = UserSessionService();
  final AudioManager _audio = AudioManager();

  static const String appPackageName = 'com.kalpanagsa.ginrummy';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$appPackageName';
  static const String supportEmail = 'support@mohangc.com';

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionUpdate);
    _audio.addListener(_onSessionUpdate);
  }

  void _onSessionUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionUpdate);
    _audio.removeListener(_onSessionUpdate);
    super.dispose();
  }

  // 1. Privacy Policy Dialog
  void _showPrivacyPolicy() {
    _audio.playButtonClick();
    showDialog(
      context: context,
      builder: (context) => _buildDetailDialog(
        title: 'PRIVACY POLICY',
        icon: Icons.privacy_tip_rounded,
        content: '''
Gin Rummy is committed to protecting user privacy.

1. Data Collection & Local Storage:
We store your display name, virtual coin balance, and selected avatar locally on your device using SharedPreferences. No personal identity verification (login, phone, email, or OTP) is required.

2. Third-Party Advertising & Analytics:
The app may integrate Google AdMob or official analytics SDKs to serve contextual advertisements. These SDKs process device identifiers in compliance with Google Play Developer Policies.

3. Zero Real Money & Data Sale:
We do not sell, trade, or transfer any personal data. All in-game coins are non-monetary virtual points.

4. Data Deletion Requests:
You can request account/data deletion at any time by clearing app storage or contacting us at $supportEmail.
''',
      ),
    );
  }

  // 2. Data Safety Dialog
  void _showDataSafety() {
    _audio.playButtonClick();
    showDialog(
      context: context,
      builder: (context) => _buildDetailDialog(
        title: 'DATA SAFETY',
        icon: Icons.security_rounded,
        content: '''
Google Play Data Safety Disclosures:

• Data Encrypted in Transit: All optional network calls (ads, play store verification) use HTTPS SSL encryption.
• Data Stored Locally: Your game state and coins remain on your device.
• No Real Money Gambling: No financial transactions, cash bets, or cash withdrawals are enabled.
• No Excessive Permissions: The app does not request location, contacts, or camera access.
''',
      ),
    );
  }

  // 3. Share App
  Future<void> _shareApp() async {
    _audio.playButtonClick();
    try {
      await Share.share(
        'Play Gin Rummy & Fun Casino Games! Download now on Google Play: $playStoreUrl',
        subject: 'Gin Rummy Android App',
      );
    } catch (e) {
      debugPrint('Error sharing app: $e');
    }
  }

  // 4. Refer & Earn
  void _showReferAndEarn() {
    _audio.playButtonClick();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1F0E07),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFFFD700), width: 2.0),
          ),
          title: const Row(
            children: [
              Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFD700)),
              SizedBox(width: 10),
              Text(
                'REFER & EARN',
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
              const Text(
                'Share your referral code with friends to earn 500 Virtual Bonus Coins for each new player!',
                style: TextStyle(color: Color(0xFFFFE082), fontSize: 13),
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF100703),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'GIN-RUMMY-7890',
                      style: TextStyle(
                        color: Color(0xFFFFFDD0),
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1.2,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          color: Color(0xFFFFD700)),
                      onPressed: () {
                        _audio.playButtonClick();
                        Clipboard.setData(
                          const ClipboardData(text: 'GIN-RUMMY-7890'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF2C190E),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(
                                  color: Color(0xFFFFD700), width: 1.5),
                            ),
                            content: const Text(
                              'Referral code copied to clipboard!',
                              style: TextStyle(color: Color(0xFFFFFDD0)),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _audio.playPopupClose();
                Navigator.of(context).pop();
              },
              child: const Text(
                'CLOSE',
                style: TextStyle(
                  color: Color(0xFFFFD700),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // 5. About App
  void _showAboutApp() {
    _audio.playButtonClick();
    showDialog(
      context: context,
      builder: (context) => _buildDetailDialog(
        title: 'ABOUT APP',
        icon: Icons.info_outline_rounded,
        content: '''
App Name: Gin Rummy
Version: 1.0.0 (Build +1)
Package Name: $appPackageName
Developer: MOHAN GC
Build Toolchain: Flutter & AGP 8.12.1

A premium casino-style Gin Rummy & card arcade app built with Flutter.
''',
      ),
    );
  }

  // 6. Terms & Conditions
  void _showTermsAndConditions() {
    _audio.playButtonClick();
    showDialog(
      context: context,
      builder: (context) => _buildDetailDialog(
        title: 'TERMS & CONDITIONS',
        icon: Icons.description_rounded,
        content: '''
By playing Gin Rummy, you agree to these terms:

1. Entertainment Purposes Only:
Gin Rummy is designed strictly for casual gaming and entertainment.

2. Virtual Currency:
In-game coins are non-monetary virtual points. Coins cannot be deposited with real cash or exchanged for real-world currency.

3. Fair Play:
Cheating, hacking, or exploiting game logic is prohibited.

4. Policy Compliance:
All features follow Google Play Developer Program Policies.
''',
      ),
    );
  }

  // 7. Contact Support
  void _showContactSupport() {
    _audio.playButtonClick();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1F0E07),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFFFD700), width: 2.0),
          ),
          title: const Row(
            children: [
              Icon(Icons.support_agent_rounded, color: Color(0xFFFFD700)),
              SizedBox(width: 10),
              Text(
                'CONTACT SUPPORT',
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Have questions or need assistance? Reach out to our support team:',
                style: TextStyle(color: Color(0xFFFFE082), fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF100703),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD700), width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.email_rounded,
                        color: Color(0xFFFFD700), size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        supportEmail,
                        style: TextStyle(
                          color: Color(0xFFFFFDD0),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          color: Color(0xFFFFD700), size: 18),
                      onPressed: () {
                        _audio.playButtonClick();
                        Clipboard.setData(
                          const ClipboardData(text: supportEmail),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF2C190E),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(
                                  color: Color(0xFFFFD700), width: 1.5),
                            ),
                            content: const Text(
                              'Support email copied to clipboard!',
                              style: TextStyle(color: Color(0xFFFFFDD0)),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                _audio.playButtonClick();
                final Uri emailUri = Uri(
                  scheme: 'mailto',
                  path: supportEmail,
                  query: 'subject=Gin Rummy Support Request',
                );
                try {
                  if (await canLaunchUrl(emailUri)) {
                    await launchUrl(emailUri);
                  }
                } catch (e) {
                  debugPrint('Could not launch email app: $e');
                }
              },
              child: const Text(
                'SEND EMAIL',
                style: TextStyle(
                  color: Color(0xFFFFD700),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                _audio.playPopupClose();
                Navigator.of(context).pop();
              },
              child: const Text(
                'CLOSE',
                style: TextStyle(
                  color: Color(0xFFFFFDD0),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // 8. Rate App
  Future<void> _rateApp() async {
    _audio.playButtonClick();
    final Uri url = Uri.parse(playStoreUrl);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF2C190E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFFFD700), width: 1.5),
              ),
              content: const Text(
                'Thank you for rating Gin Rummy on Google Play!',
                style: TextStyle(color: Color(0xFFFFFDD0)),
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error launching play store for rating: $e');
    }
  }

  Widget _buildDetailDialog({
    required String title,
    required IconData icon,
    required String content,
  }) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1F0E07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFFFD700), width: 2.0),
      ),
      title: Row(
        children: [
          Icon(icon, color: const Color(0xFFFFD700)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFFFFFDD0),
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Text(
          content,
          style: const TextStyle(
            color: Color(0xFFFFFDD0),
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            _audio.playPopupClose();
            Navigator.of(context).pop();
          },
          child: const Text(
            'CLOSE',
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // Requirement 14: Premium Sound Effects & Haptic Settings Section (NO BACKGROUND MUSIC)
  Widget _buildAudioSettingsSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A100B).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.volume_up_rounded, color: Color(0xFFFFD700), size: 22),
              SizedBox(width: 8),
              Text(
                'SOUND & HAPTIC SETTINGS',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD700),
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 1. Sound Effects (SFX) Toggle & Slider
          Row(
            children: [
              const Icon(Icons.graphic_eq_rounded, color: Color(0xFFFFD700), size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Sound Effects (SFX)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFFDD0),
                  ),
                ),
              ),
              Switch(
                value: _audio.isSfxEnabled,
                activeThumbColor: const Color(0xFF00E676),
                activeTrackColor: const Color(0xFF1E381E),
                onChanged: (val) {
                  _audio.setSfxEnabled(val);
                  _audio.playButtonClick();
                },
              ),
            ],
          ),
          if (_audio.isSfxEnabled) ...[
            Row(
              children: [
                const Text('Vol', style: TextStyle(fontSize: 11, color: Color(0xFFFFE082))),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: const Color(0xFF00E676),
                      inactiveTrackColor: const Color(0xFF1E381E),
                      thumbColor: const Color(0xFF00E676),
                    ),
                    child: Slider(
                      value: _audio.sfxVolume,
                      min: 0.0,
                      max: 1.0,
                      onChanged: (val) {
                        _audio.setSfxVolume(val);
                      },
                    ),
                  ),
                ),
                Text(
                  '${(_audio.sfxVolume * 100).round()}%',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFFFDD0)),
                ),
              ],
            ),
          ],

          const Divider(color: Color(0xFF38081C), height: 16),

          // 2. Vibration / Haptic Feedback Toggle
          Row(
            children: [
              const Icon(Icons.vibration_rounded, color: Color(0xFFFFD700), size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Haptic Vibration',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFFDD0),
                  ),
                ),
              ),
              Switch(
                value: _audio.isVibrationEnabled,
                activeThumbColor: const Color(0xFF00E5FF),
                activeTrackColor: const Color(0xFF142036),
                onChanged: (val) {
                  _audio.setVibrationEnabled(val);
                  if (val) _audio.vibrateLight();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B0E07),
      body: Stack(
        children: [
          // Clean Grey Brushed-Wood Background Image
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
                        onTap: () {
                          _audio.playButtonClick();
                          Navigator.of(context).pop();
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
                      const SizedBox(width: 12),

                      // Title
                      const Text(
                        'SETTINGS',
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

                      // Coin Balance Container
                      InkWell(
                        onTap: () {
                          _audio.playButtonClick();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const ShopScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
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
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF00E676),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Settings List
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      children: [
                        // Audio & Sound Settings Section
                        _buildAudioSettingsSection(),

                        const SizedBox(height: 12),

                        _buildSettingsRow(
                          icon: Icons.privacy_tip_rounded,
                          title: 'Privacy Policy',
                          subtitle: 'Data collection & safety declarations',
                          onTap: _showPrivacyPolicy,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.security_rounded,
                          title: 'Data Safety',
                          subtitle: 'Google Play Store compliance disclosures',
                          onTap: _showDataSafety,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.share_rounded,
                          title: 'Share App',
                          subtitle: 'Invite friends to play Gin Rummy',
                          onTap: _shareApp,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.card_giftcard_rounded,
                          title: 'Refer & Earn',
                          subtitle: 'Earn bonus virtual coins with your code',
                          onTap: _showReferAndEarn,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.description_rounded,
                          title: 'Terms & Conditions',
                          subtitle: 'Game rules & virtual point policy',
                          onTap: _showTermsAndConditions,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.support_agent_rounded,
                          title: 'Contact Support',
                          subtitle: 'Email developer for assistance',
                          onTap: _showContactSupport,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.star_rate_rounded,
                          title: 'Rate App',
                          subtitle: 'Support us on Google Play Store',
                          onTap: _rateApp,
                        ),
                        const SizedBox(height: 10),

                        _buildSettingsRow(
                          icon: Icons.info_outline_rounded,
                          title: 'About App',
                          subtitle: 'Version 1.0.0+1 | Mohangc Games',
                          onTap: _showAboutApp,
                        ),

                        const SizedBox(height: 18),

                        // Prominent No-Real-Money Disclaimer Banner
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F0C05).withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFFFD700),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.6),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.info_rounded,
                                color: Color(0xFFFFD700),
                                size: 24,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'NOTICE: Gin Rummy is a virtual-coin gaming app for entertainment only. In-game coins are virtual points and have no real-money cash value.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFFFDD0),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),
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

  Widget _buildSettingsRow({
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A100B).withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFFFD700),
              width: 1.8,
            ),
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
              // Icon Badge
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF38081C),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFFFFD700),
                  size: 24,
                ),
              ),

              const SizedBox(width: 14),

              // Title & Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFFDD0),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFFE082).withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),

              // Golden Right Chevron
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFFFD700),
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
