import 'package:flutter/material.dart';
import 'package:munire_frontend/features/auth/views/login_view.dart';
import 'package:munire_frontend/features/products/views/home_view.dart';
import 'features/auth/views/splash_view.dart';

void main() {
  runApp(const MunireHatunApp());
}

class MunireHatunApp extends StatelessWidget {
  const MunireHatunApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Münire Hatun',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: const Color(0xFFF9F6F0),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashView(),
        '/home': (context) => const HomeView(),
        '/login': (context) => const LoginView(),
        // İleride buraya /register, /profile vb. rotaları da ekleyeceğiz
      },
    );
  }
}