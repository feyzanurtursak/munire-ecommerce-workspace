import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../products/views/home_view.dart';
import 'login_view.dart';

class SplashView extends StatefulWidget {
  const SplashView({Key? key}) : super(key: key);

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  final _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _checkToken();
  }

  void _checkToken() async {
    await Future.delayed(const Duration(milliseconds: 2500));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1), // Sıcak krem zemin
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // --- GÖRSEL 1: ÜST DAİRESEL LOGO & BAŞLIK ---
              // --- GÖRSEL 1: ÜST DAİRESEL LOGO & BAŞLIK (DÜZELTİLDİ) ---
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  padding: const EdgeInsets.all(8), // Logo görselinin kenarlardan kesilmesini önler
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE8E4D9), width: 2),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'images/logo.png',
                      fit: BoxFit.contain, // Kırpma yapmadan tam ortada orijinal oranında gösterir
                      errorBuilder: (c, e, s) => const Icon(Icons.spa, color: Color(0xFF839577), size: 40),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Münire Hatun",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontFamily: 'Serif'),
              ),
              const SizedBox(height: 4),
              Text(
                "Doğal Yaşamın Sesi",
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),

              // --- GÖRSEL 1: KAVİSLİ HERO GÖRSEL ALANI ---
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(160), bottom: Radius.circular(160)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(160), bottom: Radius.circular(160)),
                    child: Image.asset(
                      'images/hero_lavender.jpeg', // Veya bir doğa görseli
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(color: const Color(0xFFE3EAD8), child: const Icon(Icons.eco, size: 80, color: Color(0xFF839577))),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // --- GÖRSEL 1: SLOGAN & AÇIKLAMA ---
              const Text(
                "Doğaya Dön, Rahatla",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontFamily: 'Serif'),
              ),
              const SizedBox(height: 8),
              Text(
                "Evinize doğanın saf güzelliklerini ve huzurunu taşıyoruz.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[600], height: 1.4),
              ),
              const SizedBox(height: 24),

              // --- GÖRSEL 1: ALT ÖNE ÇIKAN KART ---
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFFF4F1EA),
                      radius: 20,
                      child: const Icon(Icons.diamond_outlined, color: Color(0xFF839577), size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Doğal Taşlar", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF36312E))),
                          const SizedBox(height: 2),
                          Text("Enerjinizi dengeleyecek benzersiz kristal ve taş koleksiyonları.", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}