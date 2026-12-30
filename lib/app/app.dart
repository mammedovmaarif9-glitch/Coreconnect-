import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/theme/app_theme.dart';
import '../core/localization/app_localizations.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/chat/screens/chat_list_screen.dart';
import '../features/calls/widgets/incoming_call_listener.dart';

class CoreConnectApp extends StatefulWidget {
  const CoreConnectApp({super.key});

  @override
  State<CoreConnectApp> createState() => _CoreConnectAppState();
}

class _CoreConnectAppState extends State<CoreConnectApp> {
  Locale _locale = const Locale('az');

  @override
  void initState() {
    super.initState();
    AppTheme.loadBackground();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLanguage = prefs.getString('language') ?? 'az';

    if (!mounted) return;

    setState(() {
      _locale = Locale(savedLanguage);
    });
  }

  void changeLanguage(String languageCode) {
    setState(() {
      _locale = Locale(languageCode);
    });

    SharedPreferences.getInstance().then((prefs) {
      return prefs.setString('language', languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Core Connect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: _locale,
      supportedLocales: const [
        Locale('az'),
        Locale('en'),
        Locale('tr'),
        Locale('ru'),
        Locale('es'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      AppLocalizations.delegate,
      ],
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const NeonAuroraLoadingScreen();
          }

          final user = snapshot.data;

          if (user == null) {
            return const LoginScreen();
          }

          return IncomingCallListener(
            child: ChatListScreen(
              currentLanguage: _locale.languageCode,
              onLanguageChanged: changeLanguage,
            ),
          );
        },
      ),
    );
  }
}


class NeonAuroraLoadingScreen extends StatefulWidget {
  const NeonAuroraLoadingScreen({super.key});

  @override
  State<NeonAuroraLoadingScreen> createState() =>
      _NeonAuroraLoadingScreenState();
}

class _NeonAuroraLoadingScreenState
    extends State<NeonAuroraLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070817),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value * 2 * 3.141592653589793;
          return Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF070817)),
              Positioned(
                left: -130 + 55 * _sin(t),
                top: 100 + 65 * _cos(t),
                child: _glow(const Color(0xFF713BFF), 290),
              ),
              Positioned(
                right: -140 + 45 * _cos(t),
                bottom: 80 + 70 * _sin(t),
                child: _glow(const Color(0xFF00D9D0), 310),
              ),
              Positioned(
                right: 10 + 30 * _sin(t * 0.7),
                top: 80 + 40 * _cos(t * 0.7),
                child: _glow(const Color(0xFF168CFF), 190),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF11152D),
                        border: Border.all(
                          color: const Color(0xFF62E8FF).withValues(
                            alpha: 0.8,
                          ),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D9D0).withValues(
                              alpha: 0.25 + 0.2 * _sin(t).abs(),
                            ),
                            blurRadius: 35,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.hub_rounded,
                        size: 58,
                        color: Color(0xFF72F5EE),
                      ),
                    ),
                    const SizedBox(height: 27),
                    const Text(
                      'CORE CONNECT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Bağlantı başlayır...',
                      style: TextStyle(
                        color: Color(0xFF9CA9C8),
                        fontSize: 14,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: 135,
                      child: LinearProgressIndicator(
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation(
                          Color(0xFF56E8E0),
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _glow(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.34), color.withValues(alpha: 0)],
        ),
      ),
    );
  }

  double _sin(double value) {
    return _trig(value, true);
  }

  double _cos(double value) {
    return _trig(value, false);
  }

  double _trig(double value, bool sine) {
    return sine
        ? _sinValue(value)
        : _cosValue(value);
  }

  double _sinValue(double value) => math.sin(value);
  double _cosValue(double value) => math.cos(value);
}
