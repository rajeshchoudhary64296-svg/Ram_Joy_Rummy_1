import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserSessionService extends ChangeNotifier {
  static final UserSessionService _instance = UserSessionService._internal();
  factory UserSessionService() => _instance;
  UserSessionService._internal();

  String _guestName = 'Guest Player';
  int _coinBalance = 2500;
  String _selectedAvatar = 'assets/images/Regal Card Queen Avatar.png';
  Set<String> _ownedItemIds = {'avatar_queen'};
  bool _isInitialized = false;

  String get guestName => _guestName;
  int get coinBalance => _coinBalance;
  String get selectedAvatar => _selectedAvatar;
  Set<String> get ownedItemIds => Set.unmodifiable(_ownedItemIds);
  bool get isInitialized => _isInitialized;

  static const String keyGuestName = 'gin_rummy_guest_name';
  static const String keyCoinBalance = 'gin_rummy_coin_balance';
  static const String keySelectedAvatar = 'gin_rummy_selected_avatar';
  static const String keyOwnedItems = 'gin_rummy_owned_items';

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _guestName = prefs.getString(keyGuestName) ?? 'Guest Player';
      _coinBalance = prefs.getInt(keyCoinBalance) ?? 2500;
      _selectedAvatar = prefs.getString(keySelectedAvatar) ??
          'assets/images/Regal Card Queen Avatar.png';

      final savedOwned = prefs.getStringList(keyOwnedItems);
      if (savedOwned != null && savedOwned.isNotEmpty) {
        _ownedItemIds = savedOwned.toSet();
      }
    } catch (e) {
      debugPrint('Error loading UserSessionService prefs: $e');
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> updateGuestName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed.length < 2 || trimmed.length > 16) {
      return false;
    }

    _guestName = trimmed;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyGuestName, _guestName);
    } catch (e) {
      debugPrint('Error saving guest name: $e');
    }

    return true;
  }

  Future<bool> buyShopItem(String itemId, int price, {String? avatarAsset}) async {
    if (_coinBalance < price) {
      return false; // Insufficient coins
    }

    _coinBalance -= price;
    _ownedItemIds.add(itemId);

    if (avatarAsset != null) {
      _selectedAvatar = avatarAsset;
    }

    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(keyCoinBalance, _coinBalance);
      await prefs.setStringList(keyOwnedItems, _ownedItemIds.toList());
      if (avatarAsset != null) {
        await prefs.setString(keySelectedAvatar, _selectedAvatar);
      }
    } catch (e) {
      debugPrint('Error saving shop purchase: $e');
    }

    return true;
  }

  Future<void> equipAvatar(String itemId, String avatarAsset) async {
    if (!_ownedItemIds.contains(itemId)) return;

    _selectedAvatar = avatarAsset;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keySelectedAvatar, _selectedAvatar);
    } catch (e) {
      debugPrint('Error equipping avatar: $e');
    }
  }

  Future<void> addCoins(int amount) async {
    _coinBalance += amount;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(keyCoinBalance, _coinBalance);
    } catch (e) {
      debugPrint('Error saving coin addition: $e');
    }
  }
}
