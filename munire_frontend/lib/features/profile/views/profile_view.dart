import 'package:flutter/material.dart';
import '../../auth/service/auth_service.dart';
import '../../auth/views/login_view.dart';
import '../../products/views/wishlist_view.dart';
import 'profile_settings_view.dart'; // Hesap ayarları detay sayfası (veya aşağıda ekleyebileceğin form)

class ProfileView extends StatelessWidget {
  const ProfileView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C402E),
        title: const Text("Profilim", style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Color(0xFFE3EAD8),
                child: Icon(Icons.person, size: 50, color: Color(0xFF2C402E)),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Münire Hatun Kullanıcısı",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C402E),
              ),
            ),
            const SizedBox(height: 32),

            // --- YENİ EKLENEN: HESAP AYARLARI (BİLGİ GÜNCELLEME VE ŞİFRE) ---
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.settings_outlined, color: Color(0xFF2C402E)),
              title: const Text("Hesap Ayarları", style: TextStyle(color: Color(0xFF2C402E), fontWeight: FontWeight.w500)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B705C)),
              onTap: () {
                // Daha önce hazırladığımız detaylı profil güncelleme ekranına yönlendiriyoruz
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfileSettingsView()),
                );
              },
            ),
            const SizedBox(height: 12),

            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.favorite_border, color: Color(0xFF2C402E)),
              title: const Text("Favori Ürünlerim", style: TextStyle(color: Color(0xFF2C402E), fontWeight: FontWeight.w500)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B705C)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WishlistView()),
                );
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Çıkış Yap", style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500)),
              onTap: () async {
                await authService.logout();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginView()),
                      (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}