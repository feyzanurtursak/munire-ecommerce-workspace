import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // <-- ImagePicker ve XFile için gerekli import
import '../../cart/views/cart_view.dart';
import '../models/product_model.dart';
import '../../cart/services/cart_service.dart';
import '../services/wishlist_service.dart';
import '../services/product_service.dart';
import '../../../core/constants/api_constants.dart';// <-- ProductService için gerekli import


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

  // Ürünün favorilerde olup olmadığını kontrol et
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

  // Sepete Ekleme Fonksiyonu (Tek ve doğru tanım)
  void _addToCart() async {
    setState(() => _isLoading = true);
    bool success = await _cartService.addToCart(widget.product.id, _quantity);
    setState(() => _isLoading = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Ürün sepetinize eklendi"),
          duration: const Duration(seconds: 4), // Süreyi uzattık (örneğin 4 saniye)
          backgroundColor: const Color(0xFF2C402E), // Uygulamanın ana rengiyle uyumlu yaptık
          action: SnackBarAction(
            label: 'Sepete Git',
            textColor: Colors.white,
            onPressed: () {
              // Kullanıcıya sepete gitme imkanı sunan alışveriş arabası butonlu aksiyon
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CartView(), // Sepet sayfasına yönlendirir
                ),
              );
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

  // Fotoğraf Yükleme Fonksiyonu
  Future<void> _handleImageUpload() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      try {
        setState(() => _isLoading = true);
        await _productService.uploadProductImage(widget.product.id, image.path);

        setState(() => _isLoading = false);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Fotoğraf başarıyla yüklendi! 🌿")),
        );
      } catch (e) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Fotoğraf yüklenirken hata oluştu: $e")),
        );
      }
    }
  }

  // Favoriye Ekle / Çıkar Fonksiyonu
  void _toggleWishlist() async {
    bool success = await _wishlistService.toggleWishlist(widget.product.id);

    if (!mounted) return;

    if (success) {
      setState(() {
        _isFavorite = !_isFavorite;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFavorite ? "Favorilere eklendi ❤️" : "Favorilerden çıkarıldı 🤍"),
          duration: const Duration(seconds: 1),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Favori işlemi gerçekleştirilemedi.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C402E),
        title: Text(widget.product.name, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.redAccent : Colors.white,
            ),
            onPressed: _toggleWishlist,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // DetailView içinde Column'un en üstüne ekle:
              SizedBox(
                height: 280,
                child: widget.product.images.isNotEmpty
                    ? PageView.builder(
                  itemCount: widget.product.images.length,
                  itemBuilder: (context, index) {
                    return // Bulunduğu yer: ProductDetailView (ProductDetailViewState sınıfı içindeki PageView.builder)
                      Image.network(
                        '${ApiConstants.baseUrl}${widget.product.images[index]}',
                        fit: BoxFit.contain, // <-- Burayı 'BoxFit.cover' yerine 'BoxFit.contain' yapmalısın
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image),
                      );
                  },
                )
                    : const Center(child: Icon(Icons.spa_outlined, size: 80)),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.product.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C402E),
                      ),
                    ),
                  ),
                  // Fiyat ve İndirimli Fiyat Alanı
                  Row(
                    children: [
                      // Eğer eski fiyat varsa ve güncel fiyattan yüksekse üstünü çizerek göster
                      if (widget.product.oldPrice != null && widget.product.oldPrice! > widget.product.price) ...[
                        Text(
                          "${widget.product.oldPrice!.toStringAsFixed(2)} TL",
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                            decoration: TextDecoration.lineThrough, // Üstü çizili
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      // Güncel Fiyat
                      Text(
                        "${widget.product.price.toStringAsFixed(2)} TL",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B705C),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_isAdmin) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      widget.product.stock > 0 ? Icons.check_circle_outline : Icons.error_outline,
                      color: widget.product.stock > 0 ? Colors.green : Colors.red,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.product.stock > 0 ? "Stokta Var (${widget.product.stock} adet)" : "Tükendi",
                      style: TextStyle(
                        color: widget.product.stock > 0 ? const Color(0xFF2C402E) : Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _handleImageUpload,
                  icon: const Icon(Icons.upload),
                  label: const Text("Ürün Fotoğrafı Yükle"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C402E),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                "Ürün Açıklaması",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C402E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.product.description.isNotEmpty
                    ? widget.product.description
                    : "Bu ürün için henüz bir açıklama girilmemiş. Doğal taşlar ve aromaterapi ürünlerimiz özenle hazırlanmıştır.",
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF4A5D4E),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: (widget.product.stock > 0 && !_isLoading) ? _addToCart : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C402E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    "Sepete Ekle",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}