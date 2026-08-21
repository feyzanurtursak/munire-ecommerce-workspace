import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../cart/views/cart_view.dart';
import '../models/product_model.dart';
import '../../cart/services/cart_service.dart';
import '../services/wishlist_service.dart';
import '../services/product_service.dart';
import '../../../core/constants/api_constants.dart';

class ProductDetailView extends StatefulWidget {
  final ProductModel product;

  const ProductDetailView({Key? key, required this.product}) : super(key: key);

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  final CartService _cartService = CartService();
  final WishlistService _wishlistService = WishlistService();
  final ProductService _productService = ProductService();
  final ImagePicker _picker = ImagePicker();

  int _quantity = 1;
  bool _isLoading = false;
  bool _isAdmin = false;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
  }

  Future<void> _checkIfFavorite() async {
    try {
      List<ProductModel> wishlist = await _wishlistService.getWishlist();
      setState(() {
        _isFavorite = wishlist.any((item) => item.id == widget.product.id);
      });
    } catch (e) {
      print("Favori durumu kontrol edilemedi: $e");
    }
  }

  void _addToCart() async {
    setState(() => _isLoading = true);
    bool success = await _cartService.addToCart(widget.product.id, _quantity);
    setState(() => _isLoading = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Ürün sepetinize eklendi"),
          duration: const Duration(seconds: 3),
          backgroundColor: const Color(0xFF839577),
          action: SnackBarAction(
            label: 'Sepete Git',
            textColor: Colors.white,
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const CartView()));
            },
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ürün sepete eklenirken bir hata oluştu.")),
      );
    }
  }

  Future<void> _handleImageUpload() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      try {
        setState(() => _isLoading = true);
        await _productService.uploadProductImage(widget.product.id, image.path);
        setState(() => _isLoading = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Fotoğraf başarıyla yüklendi! 🌿")));
      } catch (e) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Fotoğraf yükleme hatası: $e")));
      }
    }
  }

  void _toggleWishlist() async {
    bool success = await _wishlistService.toggleWishlist(widget.product.id);
    if (!mounted) return;
    if (success) {
      setState(() => _isFavorite = !_isFavorite);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- GÖRSEL 5: DEV OVAL GÖRSEL ALANI ---
                Stack(
                  children: [
                    Container(
                      height: 380,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(160)),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(160)),
                        child: widget.product.images.isNotEmpty
                            ? Image.network(
                          '${ApiConstants.baseUrl}${widget.product.images[0]}',
                          fit: BoxFit.cover,
                        )
                            : Container(color: const Color(0xFFE8E4D9), child: const Icon(Icons.spa, size: 80, color: Color(0xFF839577))),
                      ),
                    ),
                    // Geri ve Favori Butonları
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white.withOpacity(0.85),
                              child: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)), onPressed: () => Navigator.pop(context)),
                            ),
                            CircleAvatar(
                              backgroundColor: Colors.white.withOpacity(0.85),
                              child: IconButton(
                                icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border, color: _isFavorite ? Colors.red : const Color(0xFF36312E)),
                                onPressed: _toggleWishlist,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kategori & İndirim Rozeti
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Natural Stones", style: TextStyle(color: Color(0xFF706B65), fontWeight: FontWeight.bold, fontSize: 13)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFF2E7DF), borderRadius: BorderRadius.circular(12)),
                            child: const Text("20% OFF", style: TextStyle(color: Color(0xFFB87864), fontWeight: FontWeight.bold, fontSize: 11)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Ürün Adı
                      Text(
                        widget.product.name,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontFamily: 'Serif'),
                      ),
                      const SizedBox(height: 16),

                      // --- GÖRSEL 5: OVAL FİYAT KARTI ---
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                const Text("Original Price", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                const SizedBox(height: 2),
                                Text("₺${(widget.product.price * 1.25).toStringAsFixed(0)}", style: const TextStyle(fontSize: 13, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                              ],
                            ),
                            const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                            Column(
                              children: [
                                const Text("Special Price", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                const SizedBox(height: 2),
                                Text("₺${(widget.product.price * 1.1).toStringAsFixed(0)}", style: const TextStyle(fontSize: 13, color: Colors.grey)),
                              ],
                            ),
                            Column(
                              children: [
                                const Text("Current Price", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text("₺${widget.product.price.toStringAsFixed(2)}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Açıklama
                      const Text("Description", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                      const SizedBox(height: 8),
                      Text(
                        widget.product.description.isNotEmpty ? widget.product.description : "Hand-selected raw amber pieces from the Baltic coast. Each piece contains unique organic inclusions and possesses a natural electric charge.",
                        style: const TextStyle(fontSize: 14, color: Color(0xFF706B65), height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- GÖRSEL 5: SABİT ALT BUTON BAR ---
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -4))],
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), shape: BoxShape.circle),
                    child: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF36312E)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF839577),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        onPressed: widget.product.stock > 0 && !_isLoading ? _addToCart : null,
                        child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Add to Cart", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}