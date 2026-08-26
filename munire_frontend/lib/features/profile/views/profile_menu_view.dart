import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:munire_frontend/core/network/dio_client.dart';
import 'package:munire_frontend/features/auth/views/login_view.dart';
import 'package:munire_frontend/features/profile/views/profile_view.dart';

import '../../admin/views/admin_orders_view.dart';
import '../../orders/services/order_service.dart';
import '../../orders/views/order_list_view.dart';
import '../../products/services/wishlist_service.dart';
import '../../products/views/home_view.dart';
import '../../products/views/wishlist_view.dart';
import '../../admin/views/admin_panel_view.dart';
import 'saved_addresses_view.dart';
import 'notifications_view.dart';
import 'my_coupons_view.dart';
import '../../auth/service/auth_service.dart';

class ProfileMenuView extends StatefulWidget {
  const ProfileMenuView({Key? key}) : super(key: key);

  @override
  State<ProfileMenuView> createState() => _ProfileMenuViewState();
}

class _ProfileMenuViewState extends State<ProfileMenuView> {
  final OrderService _orderService = OrderService();
  final WishlistService _wishlistService = WishlistService();

  String _firstName = "";
  String _lastName = "";
  String _email = "";
  bool _isAdmin = false;
  bool _isLoading = true;
  bool _isLoggedIn = false;

  // Gerçek Veriler
  int _orderCount = 0;
  int _wishlistCount = 0;
  int _pointsCount = 0;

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
        // Müşteri Sipariş ve Favori Sayılarını Gerçek Çekme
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
            _firstName = response.data['first_name'] ?? "";
            _lastName = response.data['last_name'] ?? "";
            _email = response.data['email'] ?? "";
            _isAdmin = response.data['is_admin'] ?? false;
            _orderCount = orderCount;
            _wishlistCount = wishlistCount;
            _pointsCount = orderCount * 50; // Her sipariş 50 Puan kazandırır
            _isLoggedIn = true;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoggedIn = false;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF8F6F1),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // --- KULLANICI BİLGİSİ ---
              _isLoading
                  ? const Padding(
                padding: EdgeInsets.all(20.0),
                child: CircularProgressIndicator(color: Color(0xFF839577)),
              )
                  : Column(
                children: [
                  Center(
                    child: Stack(
                      children: [
                        const CircleAvatar(
                          radius: 44,
                          backgroundColor: Color(0xFFE8E4D9),
                          child: Icon(Icons.person, size: 44, color: Color(0xFF839577)),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: const Color(0xFF839577),
                            child: const Icon(Icons.edit, size: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isLoggedIn ? "$_firstName $_lastName" : "Ziyaretçi",
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF36312E),
                      fontFamily: 'Serif',
                    ),
                  ),
                  const SizedBox(height: 2),
                  _isLoggedIn
                      ? Text(_email, style: TextStyle(fontSize: 12, color: Colors.grey[600]))
                      : TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginView()));
                    },
                    child: const Text("Giriş Yap / Üye Ol", style: TextStyle(color: Color(0xFF839577), fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // --- GERÇEK VERİLERLE BAĞLANMIŞ 3'LÜ İSTATİSTİK KARTI ---
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(children: [Text("$_orderCount", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))), const SizedBox(height: 2), const Text("Siparişler", style: TextStyle(fontSize: 11, color: Colors.grey))]),
                    Container(height: 26, width: 1, color: Colors.grey[200]),
                    Column(children: [Text("$_wishlistCount", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))), const SizedBox(height: 2), const Text("Favoriler", style: TextStyle(fontSize: 11, color: Colors.grey))]),
                    Container(height: 26, width: 1, color: Colors.grey[200]),
                    Column(children: [Text("$_pointsCount", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))), const SizedBox(height: 2), const Text("Puanlar", style: TextStyle(fontSize: 11, color: Colors.grey))]),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- %100 TÜRKÇE MENÜ LİSTESİ ---

              if (_isAdmin) ...[
                _buildDrawerItem(
                  icon: Icons.price_change_outlined,
                  title: "KUPON & FİYAT YÖNETİMİ",
                  isSpecial: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminPanelView()));
                  },
                ),
                const SizedBox(height: 10),
                _buildDrawerItem(
                  icon: Icons.admin_panel_settings,
                  title: "ADMİN SİPARİŞ YÖNETİMİ",
                  isSpecial: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminOrdersView()));
                  },
                ),
                const SizedBox(height: 10),
              ],

              _buildDrawerItem(
                icon: Icons.settings_outlined,
                title: "HESAP AYARLARI",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileView()));
                },
              ),
              const SizedBox(height: 10),

              _buildDrawerItem(
                icon: Icons.list_alt_outlined,
                title: "SİPARİŞLERİM",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const OrdersListView()));
                },
              ),
              const SizedBox(height: 10),

              _buildDrawerItem(
                icon: Icons.location_on_outlined,
                title: "TESLİMAT ADRESLERİM",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SavedAddressesView()));
                },
              ),
              const SizedBox(height: 10),
              _buildDrawerItem(
                icon: Icons.favorite_border,
                title: "FAVORİLERİM",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const WishlistView()));
                },
              ),
              const SizedBox(height: 10),
              _buildDrawerItem(
                icon: Icons.notifications_none_outlined,
                title: "BİLDİRİMLERİM",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsView()));
                },
              ),
              const SizedBox(height: 10),
              _buildDrawerItem(
                icon: Icons.discount_outlined,
                title: "İNDİRİM KUPONLARIM",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const MyCouponsView()));
                },
              ),
              const SizedBox(height: 16),
              _isLoggedIn
                  ? _buildDrawerItem(
                icon: Icons.logout,
                title: "ÇIKIŞ YAP",
                isDanger: true,
                onTap: () async {
                  final authService = AuthService();
                  await authService.logout();
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginView()),
                        (route) => false,
                  );
                },
              )
                  : _buildDrawerItem(
                icon: Icons.login,
                title: "GİRİŞ YAP",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginView()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSpecial = false,
    bool isDanger = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isSpecial ? const Color(0xFFF2E7DF) : Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isDanger ? const Color(0xFFFDE8E8) : (isSpecial ? Colors.amber[100] : const Color(0xFFF4F1EA)),
          radius: 18,
          child: Icon(icon, color: isDanger ? Colors.red : (isSpecial ? const Color(0xFFB87864) : const Color(0xFF839577)), size: 18),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDanger ? Colors.red : (isSpecial ? const Color(0xFFB87864) : const Color(0xFF36312E)),
            fontSize: 13,
            fontWeight: isSpecial ? FontWeight.bold : FontWeight.w600,
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: isDanger ? Colors.red : Colors.grey[400]),
        onTap: onTap,
      ),
    );
  }
}