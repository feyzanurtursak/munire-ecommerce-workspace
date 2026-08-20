import 'package:flutter/material.dart';
import 'package:munire_frontend/features/products/views/product_search_delegate.dart';
import 'package:munire_frontend/features/products/views/wishlist_view.dart';
import '../../auth/service/auth_service.dart';
import '../../auth/views/login_view.dart';
import '../../profile/views/profile_menu_view.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../services/product_service.dart';
import 'product_detail_view.dart';
import '../../cart/views/cart_view.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';

class HomeView extends StatefulWidget {
  const HomeView({Key? key}) : super(key: key);

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final ProductService _productService = ProductService();
  List<ProductModel> _products = [];
  bool _isLoading = true;
  int? _selectedCategoryId;

// Arama delegesi kullanarak hızlı arama
  void _showSearchDialog() {
    showSearch(
      context: context,
      delegate: ProductSearchDelegate(_productService),
    );
  }

  Future<void> _launchWhatsApp() async {
    final Uri whatsappUrl = Uri.parse("https://wa.me/905424290717"); // Kendi numaranı yaz

    // Doğrudan harici uygulama olarak açmayı deneyelim
    try {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      print("WhatsApp açılamadı: $e");
    }
  }

  final List<CategoryModel> _categories = [
    CategoryModel(id: 0, name: "Tümü"),
    CategoryModel(id: 1, name: "Doğal Taşlar"),
    CategoryModel(id: 2, name: "Aromaterapi"),
    CategoryModel(id: 3, name: "Bitkisel Ürünler"),
  ];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  void _fetchProducts({int? categoryId}) async {
    setState(() {
      _isLoading = true;
      _selectedCategoryId = categoryId;
    });

    List<ProductModel> products;

    // Eğer kategori seçilmemişse veya "Tümü" (id: 0) seçilmişse direkt tüm ürünleri getir
    if (categoryId == null || categoryId == 0) {
      products = await _productService.getProducts();
    } else {
      products = await _productService.getProductsByCategory(categoryId);
    }

    setState(() {
      _products = products;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      drawer: ProfileMenuView(),
      // --- BURAYI EKLE ---
      floatingActionButton: FloatingActionButton(
        onPressed: _launchWhatsApp,
        backgroundColor: const Color(0xFF25D366), // WhatsApp'ın ikonik yeşili
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'images/wp_logo.webp', // Eğer assets/images içine koyarsan
          ),
        ), // İkon olarak chat kullandık
      ),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C402E),
        // --- SOL ÜSTE PROFİL / GİRİŞ BUTONU EKLENDİ ---
        // İlgili importu eklemeyi unutma:
// import 'package:munire_frontend/features/auth/service/token_service.dart'; (veya projedeki servis dosyan)

        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(Icons.account_circle, color: Colors.white, size: 28),
              onPressed: () async {
                TokenService tokenService = TokenService();
                bool loggedIn = await tokenService.isLoggedIn();

                if (loggedIn) {
                  // Artık context doğru Scaffold'u bildiği için menü açılacak
                  Scaffold.of(context).openDrawer();
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginView()),
                  );
                }
              },
            );
          },
        ),
        // ---------------------------------------------
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Image.asset(
                'images/logo.png', // Veya assets/images/logo.png projenize göre
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.spa, color: Colors.white, size: 20);
                },
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              "Münire Hatun",
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        actions: [
          // Arama, favori ve sepet ikonlarınız...
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: const Icon(Icons.favorite, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const WishlistView()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartView()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3EAD8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "🌿 Cuma Kampanyası",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C402E),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "2000 TL ve üzeri tüm alışverişlerde kargo bedava ve sürpriz hediye!",
                      style: TextStyle(fontSize: 13, color: Color(0xFF4A5D4E)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- KATEGORİLER (Yatay Liste) ---
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = _selectedCategoryId == category.id ||
                        (_selectedCategoryId == null && category.id == 0);

                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: isSelected,
                        selectedColor: const Color(0xFF2C402E),
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF2C402E),
                          fontWeight: FontWeight.w500,
                        ),
                        onSelected: (selected) {
                          _fetchProducts(categoryId: category.id);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Ürünler",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C402E),
                ),
              ),
              const SizedBox(height: 12),

              // --- ÜRÜN LİSTESİ (Grid) ---
              _isLoading
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: CircularProgressIndicator(color: Color(0xFF2C402E)),
                ),
              )
                  : _products.isEmpty
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text("Bu kategoride henüz ürün bulunmuyor."),
                ),
              )
                  : GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _products.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.70,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  final product = _products[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailView(product: product),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: double.infinity,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF0F4EC),
                                  ),
                                  // --- URL GÖRSEL ENTEGRASYONU ---
                                  child: product.images.isNotEmpty
                                      ? Image.network(
                                    '${ApiConstants.baseUrl}${product.images[0]}',
                                    fit: BoxFit.contain, // Görselin kırpılmadan tamamının görünmesi için
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: Color(0xFF2C402E),
                                          strokeWidth: 2,
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Center(
                                        child: Icon(
                                          Icons.spa_outlined,
                                          size: 40,
                                          color: Color(0xFF2C402E),
                                        ),
                                      );
                                    },
                                  )
                                      : const Center(
                                    child: Icon(
                                      Icons.spa_outlined,
                                      size: 40,
                                      color: Color(0xFF2C402E),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF2C402E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                if (product.oldPrice != null && product.oldPrice! > product.price)
                                  Text(
                                    "${product.oldPrice!.toStringAsFixed(2)} TL",
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                Text(
                                  "${product.price.toStringAsFixed(2)} TL",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: Color(0xFF6B705C),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}