import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../auth/service/auth_service.dart';
import '../../auth/views/login_view.dart';
import '../../orders/services/order_service.dart';
import '../../orders/views/order_list_view.dart';
import '../../products/services/wishlist_service.dart';
import '../../products/views/wishlist_view.dart';
import 'profile_settings_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({Key? key}) : super(key: key);

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final AuthService _authService = AuthService();
  final OrderService _orderService = OrderService();
  final WishlistService _wishlistService = WishlistService();

  String _fullName = "Münire Hatun Kullanıcısı";
  String _email = "";
  bool _isLoading = true;
  int _orderCount = 0;
  int _wishlistCount = 0;
  int _pointsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    try {
      final dioClient = DioClient();
      final response = await dioClient.get('/profile/me');

      int orderCount = 0;
      int wishlistCount = 0;
      try {
        final orders = await _orderService.getUserOrders();
        orderCount = orders.length;
      } catch (_) {}

      try {
        final wishlist = await _wishlistService.getWishlist();
        wishlistCount = wishlist.length;
      } catch (_) {}

      if (mounted) {
        setState(() {
          if (response.statusCode == 200 && response.data != null) {
            String fName = response.data['first_name'] ?? "";
            String lName = response.data['last_name'] ?? "";
            _fullName = "$fName $lName".trim();
            if (_fullName.isEmpty) _fullName = "Münire Hatun Kullanıcısı";
            _email = response.data['email'] ?? "";
          }
          _orderCount = orderCount;
          _wishlistCount = wishlistCount;
          _pointsCount = orderCount * 50;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Profilim",
          style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF36312E)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileSettingsView())).then((_) => _loadProfileData()),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // AVATAR VE İSİM
            Center(
              child: Stack(
                children: [
                  const CircleAvatar(
                    radius: 46,
                    backgroundColor: Color(0xFFE8E4D9),
                    child: Icon(Icons.person, size: 46, color: Color(0xFF839577)),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 13,
                      backgroundColor: const Color(0xFF839577),
                      child: const Icon(Icons.edit, size: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                _fullName,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontFamily: 'Serif'),
              ),
            ),
            const SizedBox(height: 4),
            if (_email.isNotEmpty)
              Center(child: Text(_email, style: TextStyle(fontSize: 12, color: Colors.grey[600]))),
            const SizedBox(height: 24),

            // GERÇEK İSTATİSTİK KARTI
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(children: [Text("$_orderCount", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))), const SizedBox(height: 4), const Text("Siparişler", style: TextStyle(fontSize: 11, color: Colors.grey))]),
                  Container(height: 30, width: 1, color: Colors.grey[200]),
                  Column(children: [Text("$_wishlistCount", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))), const SizedBox(height: 4), const Text("Favoriler", style: TextStyle(fontSize: 11, color: Colors.grey))]),
                  Container(height: 30, width: 1, color: Colors.grey[200]),
                  Column(children: [Text("$_pointsCount", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))), const SizedBox(height: 4), const Text("Puanlar", style: TextStyle(fontSize: 11, color: Colors.grey))]),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text("Hesap Ayarları", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
            const SizedBox(height: 12),

            _buildMenuItem(Icons.person_outline, "Kişisel Bilgilerim", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileSettingsView())).then((_) => _loadProfileData())),
            const SizedBox(height: 10),
            _buildMenuItem(Icons.list_alt_outlined, "Siparişlerim", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrdersListView()))),
            const SizedBox(height: 10),
            _buildMenuItem(Icons.favorite_border, "Favori Ürünlerim", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const WishlistView()))),
            const SizedBox(height: 10),
            _buildMenuItem(Icons.location_on_outlined, "Teslimat Adreslerim", () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sipariş verirken kaydettiğiniz adresler burada listelenir.")));
            }),
            const SizedBox(height: 10),
            _buildMenuItem(Icons.payment_outlined, "Ödeme Yöntemlerim", () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sipariş verirken kaydettiğiniz kartlar burada listelenir.")));
            }),
            const SizedBox(height: 24),

            // ÇIKIŞ YAP
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 5)],
              ),
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFDE8E8), radius: 18, child: Icon(Icons.logout, color: Colors.red, size: 18)),
                title: const Text("Çıkış Yap", style: TextStyle(color: Colors.red, fontSize: 14, fontWeight: FontWeight.w600)),
                onTap: () async {
                  await _authService.logout();
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginView()), (route) => false);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: const Color(0xFFF4F1EA), radius: 18, child: Icon(icon, color: const Color(0xFF839577), size: 18)),
        title: Text(title, style: const TextStyle(color: Color(0xFF36312E), fontSize: 14, fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}