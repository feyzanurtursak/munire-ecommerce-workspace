import 'package:flutter/material.dart';
import 'package:munire_frontend/features/auth/views/login_view.dart';
import 'package:munire_frontend/features/products/views/home_view.dart';
import 'features/auth/views/splash_view.dart';
import 'core/theme/theme_provider.dart';

void main() {
  runApp(const MunireHatunApp());
}

class MunireHatunApp extends StatefulWidget {
  const MunireHatunApp({Key? key}) : super(key: key);

  @override
  State<MunireHatunApp> createState() => _MunireHatunAppState();
}

class _MunireHatunAppState extends State<MunireHatunApp> {
  final ThemeProvider _themeProvider = ThemeProvider();

  @override
  void initState() {
    super.initState();
    _themeProvider.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Münire Hatun',
      debugShowCheckedModeBanner: false,
      themeMode: _themeProvider.themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8F6F1),
        primaryColor: const Color(0xFF839577),
        cardColor: Colors.white,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF141814),
        primaryColor: const Color(0xFF839577),
        cardColor: const Color(0xFF202621),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashView(),
        '/home': (context) => const HomeView(),
        '/login': (context) => const LoginView(),
      },
    );
  }
}
