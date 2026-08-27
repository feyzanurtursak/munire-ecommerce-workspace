import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../products/views/home_view.dart';
import 'login_view.dart';
import '../../../core/theme/theme_provider.dart';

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
    await Future.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
          child: Column(
            children: [
              const SizedBox(height: 16),
              // --- ÜST DAİRESEL LOGO & BAŞLIK ---
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.card(context),
                    border: Border.all(color: isDark ? const Color(0xFF2C402E) : const Color(0xFFE8E4D9), width: 2),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 10)],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'images/logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (c, e, s) => const Icon(Icons.spa, color: Color(0xFF839577), size: 40),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Münire Hatun",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text(context),
                  fontFamily: 'Serif',
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Önce Doğal Yaşam...",
                style: TextStyle(fontSize: 14, color: AppColors.subtext(context), fontStyle: FontStyle.italic, letterSpacing: 0.3),
              ),
              const SizedBox(height: 20),

              // --- KAVİSLİ HERO GÖRSEL ALANI (GERÇEK ÜRÜNLER) ---
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(140), bottom: Radius.circular(140)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.4 : 0.08), blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(140), bottom: Radius.circular(140)),
                    child: Image.asset(
                      'images/hero_lavender.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        color: isDark ? const Color(0xFF1E2620) : const Color(0xFFE3EAD8),
                        child: const Icon(Icons.eco, size: 80, color: Color(0xFF839577)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // --- SLOGAN & AÇIKLAMA ---
              Text(
                "Doğaya Dön, Rahatla",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text(context),
                  fontFamily: 'Serif',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Evinize doğanın saf güzelliklerini ve huzurunu taşıyoruz.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.subtext(context), height: 1.4),
              ),
              const SizedBox(height: 18),

              // --- ALT ÖNE ÇIKAN KART ---
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 8)],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: isDark ? const Color(0xFF283029) : const Color(0xFFF4F1EA),
                      radius: 20,
                      child: const Icon(Icons.spa_outlined, color: Color(0xFF839577), size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Doğal Hidrosol & Yağlar", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context))),
                          const SizedBox(height: 2),
                          Text("Gül suyu, soğuk sıkım yağlar ve saf distilasyon özleri.", style: TextStyle(fontSize: 11, color: AppColors.subtext(context))),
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
