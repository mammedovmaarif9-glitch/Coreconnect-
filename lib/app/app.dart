import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/theme/app_theme.dart';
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
      ],
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          final user = snapshot.data;

          if (user == null) {
            return const LoginScreen();
          }

          return const IncomingCallListener(child: ChatListScreen());
        },
      ),
    );
  }
}
