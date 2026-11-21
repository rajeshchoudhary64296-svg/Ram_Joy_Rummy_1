enum SlotSymbolType {
  jackpotEmblem,
  seven,
  crown,
  bar,
  diamond,
  bell,
  cherries,
  clover,
  coins,
}

class SlotSymbol {
  final SlotSymbolType type;
  final String name;
  final String assetPath;
  final int baseMultiplier;

  const SlotSymbol({
    required this.type,
    required this.name,
    required this.assetPath,
    required this.baseMultiplier,
  });

  static const List<SlotSymbol> allSymbols = [
    SlotSymbol(
      type: SlotSymbolType.jackpotEmblem,
      name: 'Jackpot',
      assetPath: 'assets/images/jackpot game/Glossy 3D Jackpot Emblem.png',
      baseMultiplier: 500,
    ),
    SlotSymbol(
      type: SlotSymbolType.seven,
      name: 'Red 7',
      assetPath: 'assets/images/jackpot game/Glossy Red Seven Slot Icon.png',
      baseMultiplier: 200,
    ),
    SlotSymbol(
      type: SlotSymbolType.crown,
      name: 'Royal Crown',
      assetPath: 'assets/images/jackpot game/Glossy Golden Royal Crown Icon.png',
      baseMultiplier: 100,
    ),
    SlotSymbol(
      type: SlotSymbolType.bar,
      name: 'BAR',
      assetPath: 'assets/images/jackpot game/Glossy Golden BAR Sign.png',
      baseMultiplier: 50,
    ),
    SlotSymbol(
      type: SlotSymbolType.diamond,
      name: 'Diamond',
      assetPath: 'assets/images/jackpot game/Glossy Blue Diamond Gem Icon.png',
      baseMultiplier: 40,
    ),
    SlotSymbol(
      type: SlotSymbolType.bell,
      name: 'Bell',
      assetPath: 'assets/images/jackpot game/Glossy Golden Bell Icon.png',
      baseMultiplier: 30,
    ),
    SlotSymbol(
      type: SlotSymbolType.cherries,
      name: 'Cherries',
      assetPath: 'assets/images/jackpot game/Glossy Red Cherries with Green Leaf.png',
      baseMultiplier: 20,
    ),
    SlotSymbol(
      type: SlotSymbolType.clover,
      name: 'Clover',
      assetPath: 'assets/images/jackpot game/Glossy Green Four-Leaf Clover.png',
      baseMultiplier: 15,
    ),
    SlotSymbol(
      type: SlotSymbolType.coins,
      name: 'Coins',
      assetPath: 'assets/images/jackpot game/Glossy Gold Coin Stacks with Stars.png',
      baseMultiplier: 10,
    ),
  ];
}

class SpinResult {
  final List<List<SlotSymbol>> reelsGrid; // 5 reels x 3 rows
  final int totalWinCoins;
  final bool isBigWin;
  final String winMessage;

  const SpinResult({
    required this.reelsGrid,
    required this.totalWinCoins,
    required this.isBigWin,
    required this.winMessage,
  });
}
