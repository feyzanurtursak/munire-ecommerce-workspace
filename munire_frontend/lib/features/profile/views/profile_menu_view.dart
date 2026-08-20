import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:munire_frontend/core/network/dio_client.dart'; // Projendeki DioClient yolu
import 'package:munire_frontend/features/auth/views/login_view.dart';
import 'package:munire_frontend/features/profile/views/profile_view.dart';

import '../../orders/views/order_list_view.dart';
import '../../products/views/home_view.dart';
import '../../products/views/wishlist_view.dart';
// import 'package:munire_frontend/features/auth/service/token_service.dart'; // Token servisi yoluna göre


class ProfileMenuView extends StatefulWidget {
  const ProfileMenuView({Key? key}) : super(key: key);

  @override
  State<ProfileMenuView> createState() => _ProfileMenuViewState();
}

class _ProfileMenuViewState extends State<ProfileMenuView> {
  String _firstName = "";
  String _lastName = "";
  String _email = "";
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  Future<void> _fetchUserProfile() async {
    try {
      final dioClient = DioClient();
      final response = await dioClient.get('/profile/me');

      if (response.statusCode == 200 && response.data != null) {
        setState(() {
          _firstName = response.data['first_name'] ?? "";
          _lastName = response.data['last_name'] ?? "";
          _email = response.data['email'] ?? "";
          _isLoggedIn = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoggedIn = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          _isLoading
              ? const UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF2C402E)),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: CircularProgressIndicator(color: Color(0xFF2C402E)),
            ),
            accountName: Text("Yükleniyor..."),
            accountEmail: Text(""),
          )
              : _isLoggedIn
              ? UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              color: Color(0xFF2C402E),
            ),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: Color(0xFF2C402E), size: 32),
            ),
            accountName: Text("$_firstName $_lastName", style: const TextStyle(fontWeight: FontWeight.bold)),
            accountEmail: Text(_email),
          )
              : UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              color: Color(0xFF2C402E),
            ),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person_outline, color: Color(0xFF2C402E), size: 32),
            ),
            accountName: const Text("Ziyaretçi"),
            accountEmail: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginView()),
                );
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              child: const Text(
                "Giriş Yap / Üye Ol",
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text("HESAP AYARLARI"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileView()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.list_alt),
            title: const Text("SİPARİŞLERİM"),
            onTap: () {
              Navigator.pop(context); // Önce drawer menüyü kapat
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const OrdersListView()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.location_on),
            title: const Text("ADRESLERİM"),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border, color: Color(0xFF2C402E)),
            title: const Text("Favorilerim", style: TextStyle(color: Color(0xFF2C402E), fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B705C)),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const WishlistView()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text("BİLDİRİMLERİM"),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.discount),
            title: const Text("İNDİRİM KUPONLARIM"),
            onTap: () {},
          ),
          const Divider(),
          _isLoggedIn
              ? ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("ÇIKIŞ YAP", style: TextStyle(color: Colors.red)),
            onTap: () async {
              const storage = FlutterSecureStorage();
              await storage.delete(key: 'jwt_token'); // Token'ı güvenli alandan siliyoruz

              Navigator.pop(context); // Menüyü kapat

              // Login yerine doğrudan HomeView'a yönlendirip tüm geçmiş rotaları temizleyelim:
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const HomeView()),
                    (route) => false,
              );
            },
          )
              : ListTile(
            leading: const Icon(Icons.login, color: Color(0xFF2C402E)),
            title: const Text("GİRİŞ YAP", style: TextStyle(color: Color(0xFF2C402E), fontWeight: FontWeight.bold)),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginView()),
              );
            },
          ),
        ],
      ),
    );
  }
}