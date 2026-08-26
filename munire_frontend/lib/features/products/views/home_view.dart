import 'package:flutter/material.dart';
import 'package:munire_frontend/features/products/views/product_search_delegate.dart';
import 'package:munire_frontend/features/products/views/wishlist_view.dart';
import '../../profile/views/profile_menu_view.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../services/product_service.dart';
import '../services/wishlist_service.dart';
import 'product_detail_view.dart';
import '../../cart/views/cart_view.dart';
import '../../cart/services/cart_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';

class HomeView extends StatefulWidget {
  const HomeView({Key? key}) : super(key: key);

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final ProductService _productService = ProductService();
  final CartService _cartService = CartService();
  final WishlistService _wishlistService = WishlistService();

  List<ProductModel> _products = [];
  Set<int> _wishlistProductIds = {}; // Favorideki ürün ID'leri
  bool _isLoading = true;
  int? _selectedCategoryId;

  // Canlı Sepet Bilgileri
  int _cartItemCount = 0;
  double _cartTotalAmount = 0.0;

  final List<CategoryModel> _categories = [
    CategoryModel(id: 0, name: "Tümü"),
    CategoryModel(id: 1, name: "Doğal Taşlar"),
    CategoryModel(id: 2, name: "Aromaterapi"),
    CategoryModel(id: 3, name: "Doğal Ürünler"),
  ];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    _fetchCartSummary();
    _fetchWishlist();
  }

  void _showSearchDialog() {
    showSearch(
      context: context,
      delegate: ProductSearchDelegate(_productService),
    );
  }

  Future<void> _launchWhatsApp() async {
    final Uri whatsappUrl = Uri.parse("https://wa.me/905424290717");
    try {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      print("WhatsApp açılamadı: $e");
    }
  }

  // Backend'den Canlı Sepet Özetini Çekme
  Future<void> _fetchCartSummary() async {
    try {
      final cartData = await _cartService.getCart();
      final items = cartData['items'] as List? ?? [];
      int totalItems = 0;
      double totalAmount = 0.0;

      for (var item in items) {
        int qty = item['quantity'] ?? 1;
        double price = (item['product']['price'] ?? 0.0).toDouble();
        totalItems += qty;
        totalAmount += (price * qty);
      }

      if (mounted) {
        setState(() {
          _cartItemCount = totalItems;
          _cartTotalAmount = totalAmount;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cartItemCount = 0;
          _cartTotalAmount = 0.0;
        });
      }
    }
  }

  // Favorideki ürünleri çekme
  Future<void> _fetchWishlist() async {
    try {
      final wishlist = await _wishlistService.getWishlist();
      if (mounted) {
        setState(() {
          _wishlistProductIds = wishlist.map((p) => p.id).toSet();
        });
      }
    } catch (_) {}
  }

  // Ürünleri Çekme
  void _fetchProducts({int? categoryId}) async {
    setState(() {
      _isLoading = true;
      _selectedCategoryId = categoryId;
    });

    List<ProductModel> products;
    if (categoryId == null || categoryId == 0) {
      products = await _productService.getProducts();
    } else {
      products = await _productService.getProductsByCategory(categoryId);
    }

    if (mounted) {
      setState(() {
        _products = products;
        _isLoading = false;
      });
    }
  }

  // Kalp ikonuna basıldığında favori durumunu anında değiştirme
  Future<void> _toggleFavorite(ProductModel product) async {
    final bool isFav = _wishlistProductIds.contains(product.id);

    // Hızlı UI tepkisi
    setState(() {
      if (isFav) {
        _wishlistProductIds.remove(product.id);
      } else {
        _wishlistProductIds.add(product.id);
      }
    });

    final success = await _wishlistService.toggleWishlist(product.id);
    if (!success && mounted) {
      // Başarısız olursa geri al
      setState(() {
        if (isFav) {
          _wishlistProductIds.add(product.id);
        } else {
          _wishlistProductIds.remove(product.id);
        }
      });
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isFav ? "${product.name} favorilerden çıkarıldı" : "${product.name} favorilere eklendi ❤️"),
          duration: const Duration(seconds: 1),
          backgroundColor: isFav ? Colors.grey[800] : const Color(0xFF839577),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      drawer: const ProfileMenuView(),
      floatingActionButton: FloatingActionButton(
        onPressed: _launchWhatsApp,
        backgroundColor: const Color(0xFF25D366),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'images/wp_logo.webp',
            errorBuilder: (c, e, s) => const Icon(Icons.chat, color: Colors.white),
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 16, 20, _cartItemCount > 0 ? 100 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- HEADER & HAMBURGER MENÜ ---
                  Builder(
                    builder: (scaffoldContext) {
                      return Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              icon: const Icon(Icons.menu, color: Color(0xFF36312E)),
                              onPressed: () {
                                Scaffold.of(scaffoldContext).openDrawer();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Image.asset(
                                    'images/logo.png',
                                    fit: BoxFit.contain,
                                    errorBuilder: (c, e, s) => const Icon(Icons.spa, color: Color(0xFF839577), size: 28),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text(
                                        "Münire Hatun",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF36312E),
                                          fontFamily: 'Serif',
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        "Natural Living, Pure Essence",
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[600],
                                          fontStyle: FontStyle.italic,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              icon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF36312E)),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const CartView()),
                                ).then((_) => _fetchCartSummary());
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // --- ARAMA ÇUBUĞU ---
                  GestureDetector(
                    onTap: _showSearchDialog,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search, color: Colors.grey[500]),
                          const SizedBox(width: 10),
                          Text(
                            "Doğal ürünlerde ara...",
                            style: TextStyle(color: Colors.grey[500], fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- KATEGORİ SEÇİMİ ---
                  SizedBox(
                    height: 44,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        final isSelected = _selectedCategoryId == category.id || (_selectedCategoryId == null && category.id == 0);

                        return Padding(
                          padding: const EdgeInsets.only(right: 10.0),
                          child: InkWell(
                            onTap: () => _fetchProducts(categoryId: category.id),
                            borderRadius: BorderRadius.circular(30),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFF839577) : Colors.white,
                                borderRadius: BorderRadius.circular(30),
                                border: isSelected ? null : Border.all(color: Colors.grey[300]!),
                              ),
                              child: Row(
                                children: [
                                  if (category.id == 0) Icon(Icons.grid_view, size: 16, color: isSelected ? Colors.white : const Color(0xFF36312E)),
                                  if (category.id == 1) Icon(Icons.landscape, size: 16, color: isSelected ? Colors.white : const Color(0xFF36312E)),
                                  if (category.id == 2) Icon(Icons.air, size: 16, color: isSelected ? Colors.white : const Color(0xFF36312E)),
                                  if (category.id == 3) Icon(Icons.spa, size: 16, color: isSelected ? Colors.white : const Color(0xFF36312E)),
                                  const SizedBox(width: 6),
                                  Text(
                                    category.name,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : const Color(0xFF36312E),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // --- BAŞLIK ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Öne Çıkan Koleksiyon",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E)),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: Text("Tümünü Gör", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // --- ÜRÜN GRID LİSTESİ ---
                  _isLoading
                      ? const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: Color(0xFF839577))))
                      : _products.isEmpty
                      ? const Center(child: Padding(padding: EdgeInsets.all(32), child: Text("Bu kategoride ürün bulunmuyor.")))
                      : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _products.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.65,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 16,
                    ),
                    itemBuilder: (context, index) {
                      final product = _products[index];
                      final bool isFav = _wishlistProductIds.contains(product.id);

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => ProductDetailView(product: product)),
                          ).then((_) => _fetchCartSummary());
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      // Görsel
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(20),
                                        child: Container(
                                          width: double.infinity,
                                          height: double.infinity,
                                          color: const Color(0xFFF4F1EA),
                                          child: product.images.isNotEmpty
                                              ? Image.network(
                                            '${ApiConstants.baseUrl}${product.images[0]}',
                                            fit: BoxFit.cover,
                                            errorBuilder: (c, e, s) => const Icon(
                                              Icons.spa_outlined,
                                              size: 40,
                                              color: Color(0xFF839577),
                                            ),
                                          )
                                              : const Icon(
                                            Icons.spa_outlined,
                                            size: 40,
                                            color: Color(0xFF839577),
                                          ),
                                        ),
                                      ),

                                      // ❤️ HIZLI FAVORİ BUTONU ❤️
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: GestureDetector(
                                          onTap: () => _toggleFavorite(product),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.9),
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withOpacity(0.08),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              isFav ? Icons.favorite : Icons.favorite_border,
                                              color: isFav ? Colors.red : const Color(0xFF36312E),
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E)),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text("₺${product.price.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E))),
                                    const SizedBox(width: 6),
                                    if (product.oldPrice != null && product.oldPrice! > product.price) ...[
                                      Text("₺${product.oldPrice!.toStringAsFixed(0)}", style: const TextStyle(fontSize: 11, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 32,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(color: Colors.grey[300]!),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (context) => ProductDetailView(product: product)),
                                      ).then((_) => _fetchCartSummary());
                                    },
                                    child: const Text("Detayları İncele", style: TextStyle(fontSize: 12, color: Color(0xFF36312E), fontWeight: FontWeight.w600)),
                                  ),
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

            // --- CANLI YÜZEN SEPET BARI ---
            if (_cartItemCount > 0)
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A3533),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text("$_cartItemCount Ürün", style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          Text("₺${_cartTotalAmount.toStringAsFixed(2)}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF839577),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const CartView()),
                          ).then((_) => _fetchCartSummary());
                        },
                        child: const Text("Sepete Git", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
