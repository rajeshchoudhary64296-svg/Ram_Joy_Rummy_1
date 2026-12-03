import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ram_1_gin_rummy/main.dart';
import 'package:ram_1_gin_rummy/screens/andar_bahar_screen.dart';
import 'package:ram_1_gin_rummy/screens/aviator_screen.dart';
import 'package:ram_1_gin_rummy/screens/color_block_screen.dart';
import 'package:ram_1_gin_rummy/screens/game_zone_screen.dart';
import 'package:ram_1_gin_rummy/screens/jackpot_screen.dart';
import 'package:ram_1_gin_rummy/screens/loading_screen.dart';
import 'package:ram_1_gin_rummy/screens/home_screen.dart';
import 'package:ram_1_gin_rummy/screens/math_quiz_screen.dart';
import 'package:ram_1_gin_rummy/screens/reward_screen.dart';
import 'package:ram_1_gin_rummy/screens/scratch_card_screen.dart';
import 'package:ram_1_gin_rummy/screens/spin_wheel_screen.dart';

void main() {
  testWidgets('Joy Rummy app smoke test - LoadingScreen displays progress UI',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GinRummyApp());

    expect(find.byType(LoadingScreen), findsOneWidget);
    expect(find.textContaining('Loading'), findsOneWidget);
  });

  testWidgets(
      'LoadingScreen animates progress and navigates to HomeScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoadingScreen(
          animationDuration: Duration(milliseconds: 500),
        ),
      ),
    );

    expect(find.textContaining('Loading'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    // Fast-forward animation duration and let page transition settle
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.textContaining('Guest'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Reward'), findsOneWidget);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Game'), findsOneWidget);
  });

  testWidgets('JackpotScreen renders landscape slot machine controls and 3/3 counter',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: JackpotScreen(),
      ),
    );

    expect(find.byType(JackpotScreen), findsOneWidget);
    expect(find.text('FREE SPINS: 3/3'), findsOneWidget);
    expect(find.text('BET'), findsOneWidget);
    expect(find.text('WIN'), findsOneWidget);
  });

  testWidgets('SpinWheelScreen renders 3D casino wheel and spin controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SpinWheelScreen(),
      ),
    );

    expect(find.byType(SpinWheelScreen), findsOneWidget);
    expect(find.text('FREE SPINS: 3/3'), findsOneWidget);
    expect(find.text('WATCH AD – GET 1 EXTRA SPIN'), findsOneWidget);
  });

  testWidgets('MathQuizScreen renders level selection cards',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MathQuizScreen(),
      ),
    );

    expect(find.byType(MathQuizScreen), findsOneWidget);
    expect(find.text('CHOOSE LEVEL'), findsOneWidget);
    expect(find.text('EASY'), findsOneWidget);
    expect(find.text('MEDIUM'), findsOneWidget);
    expect(find.text('HARD'), findsOneWidget);
  });

  testWidgets('AviatorScreen renders flight graph and dual betting controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AviatorScreen(),
      ),
    );

    expect(find.byType(AviatorScreen), findsOneWidget);
    expect(find.textContaining('FREE BETS'), findsWidgets);
    expect(find.textContaining('BET 1'), findsWidgets);
    expect(find.textContaining('BET 2'), findsWidgets);
    expect(find.text('RECENT ROUNDS'), findsOneWidget);
  });

  testWidgets('AndarBaharScreen renders casino table and chips controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AndarBaharScreen(),
      ),
    );

    expect(find.byType(AndarBaharScreen), findsOneWidget);
    expect(find.text('Andar'), findsOneWidget);
    expect(find.text('Bahar'), findsOneWidget);
    expect(find.text('JOKER'), findsOneWidget);
    expect(find.textContaining('FREE BETS'), findsOneWidget);
  });

  testWidgets('ColorBlockScreen renders 10x10 board grid and level stats',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ColorBlockScreen(),
      ),
    );

    expect(find.byType(ColorBlockScreen), findsOneWidget);
    expect(find.textContaining('LEVEL'), findsOneWidget);
    expect(find.textContaining('SCORE :'), findsOneWidget);
    expect(find.textContaining('TARGET'), findsOneWidget);
  });

  testWidgets('ScratchCardScreen renders TASKS header and scratch cards',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ScratchCardScreen(),
      ),
    );

    expect(find.byType(ScratchCardScreen), findsOneWidget);
    expect(find.text('TASKS'), findsOneWidget);
    expect(find.text('EARN COINS'), findsOneWidget);
  });

  testWidgets('RewardScreen renders REWARDS & BONUS header and Daily Rewards',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RewardScreen(),
      ),
    );

    expect(find.byType(RewardScreen), findsOneWidget);
    expect(find.text('REWARDS & BONUS'), findsOneWidget);
    expect(find.text('DAILY REWARDS'), findsOneWidget);
  });

  testWidgets('GameZoneScreen renders GAME ZONE header and game cards',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameZoneScreen(),
      ),
    );

    expect(find.byType(GameZoneScreen), findsOneWidget);
    expect(find.text('GAME ZONE'), findsOneWidget);
    expect(find.text('777 Jackpot Slot'), findsOneWidget);
  });
}
