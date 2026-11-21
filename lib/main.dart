import 'dart:ui';
import 'package:flutter/material.dart';
import 'screens/loading_screen.dart';
import 'services/admob_service.dart';
import 'services/audio_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global Flutter Framework Error Handler (Prevents Fatal App Crashes)
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Uncaught Flutter Error: ${details.exceptionAsString()}');
  };

  // Asynchronous/Platform Exception Handler
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught Platform Exception: $error');
    return true; // Handled safely without crashing process
  };

  await AdMobService().init();
  await AudioManager().init();
  runApp(const GinRummyApp());
}

class GinRummyApp extends StatefulWidget {
  const GinRummyApp({super.key});

  @override
  State<GinRummyApp> createState() => _GinRummyAppState();
}

class _GinRummyAppState extends State<GinRummyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AdMobService().showAppOpenAdIfAvailable();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gin Rummy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.amber,
        scaffoldBackgroundColor: const Color(0xFF1B0E07),
        useMaterial3: true,
      ),
      home: const LoadingScreen(),
    );
  }
}
