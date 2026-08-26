import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../cart/views/cart_view.dart';
import '../models/product_model.dart';
import '../../cart/services/cart_service.dart';
import '../services/wishlist_service.dart';
import '../services/product_service.dart';
import '../services/review_service.dart';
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
  final ReviewService _reviewService = ReviewService();
  final ImagePicker _picker = ImagePicker();

  int _quantity = 1;
  bool _isLoading = false;
  bool _isFavorite = false;

  List<ReviewModel> _reviews = [];
  double _averageRating = 5.0;
  bool _isLoadingReviews = true;
  ReviewPermission? _reviewPermission;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
    _fetchReviews();
  }

  Future<void> _fetchReviews() async {
    setState(() => _isLoadingReviews = true);
    final reviews = await _reviewService.getProductReviews(widget.product.id);
    double avg = 5.0;
    if (reviews.isNotEmpty) {
      int sum = reviews.fold(0, (prev, element) => prev + element.rating);
      avg = sum / reviews.length;
    }

    // Kullanıcının yorum yapma yetkisini kontrol et
    ReviewPermission? permission;
    try {
      permission = await _reviewService.canUserReview(widget.product.id);
    } catch (_) {}

    if (mounted) {
      setState(() {
        _reviews = reviews;
        _averageRating = avg;
        _reviewPermission = permission;
        _isLoadingReviews = false;
      });
    }
  }

  Future<void> _checkIfFavorite() async {
    try {
      List<ProductModel> wishlist = await _wishlistService.getWishlist();
      setState(() {
        _isFavorite = wishlist.any((item) => item.id == widget.product.id);
      });
    } catch (_) {}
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
    }
  }

  void _toggleWishlist() async {
    bool success = await _wishlistService.toggleWishlist(widget.product.id);
    if (!mounted) return;
    if (success) {
      setState(() => _isFavorite = !_isFavorite);
    }
  }

  // --- İNTERAKTİF 5 YILDIZLI YORUM EKLEME PENCERESİ ---
  void _showAddReviewDialog() {
    int selectedRating = 5;
    final TextEditingController commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Row(
                children: [
                  Icon(Icons.rate_review_outlined, color: Color(0xFF839577)),
                  SizedBox(width: 8),
                  Text("Değerlendirme Yap", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Ürünümüze verdiğiniz puanı seçiniz:", style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 12),

                  // 5 Sarı Yıldız Seçici
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      int starValue = index + 1;
                      return IconButton(
                        icon: Icon(
                          starValue <= selectedRating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                        onPressed: () {
                          setDialogState(() => selectedRating = starValue);
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Ürün hakkındaki düşüncelerinizi yazın (isteğe bağlı)...",
                      filled: true,
                      fillColor: const Color(0xFFF4F1EA),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal", style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () async {
                    try {
                      await _reviewService.addReview(widget.product.id, selectedRating, commentController.text.trim());
                      if (!mounted) return;
                      Navigator.pop(context);
                      _fetchReviews(); // Yorumları canlı yenile
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Yorumunuz başarıyla iletildi! ⭐"), backgroundColor: Color(0xFF839577)));
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text("Yorumu Gönder", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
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
                // DEV OVAL GÖRSEL
                Stack(
                  children: [
                    Container(
                      height: 360,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(140)),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(140)),
                        child: widget.product.images.isNotEmpty
                            ? Image.network(
                          '${ApiConstants.baseUrl}${widget.product.images[0]}',
                          fit: BoxFit.cover,
                        )
                            : Container(color: const Color(0xFFE8E4D9), child: const Icon(Icons.spa, size: 80, color: Color(0xFF839577))),
                      ),
                    ),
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
                const SizedBox(height: 20),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ürün Adı
                      Text(
                        widget.product.name,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontFamily: 'Serif'),
                      ),
                      const SizedBox(height: 6),

                      // YILDIZLI ORTALAMA PUAN KARTI
                      Row(
                        children: [
                          Row(
                            children: List.generate(5, (index) {
                              return Icon(
                                index < _averageRating.round() ? Icons.star : Icons.star_border,
                                color: Colors.amber,
                                size: 18,
                              );
                            }),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${_averageRating.toStringAsFixed(1)} / 5",
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "(${_reviews.length} Değerlendirme)",
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // FİYAT KARTI
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Ürün Fiyatı", style: TextStyle(color: Colors.grey, fontSize: 13)),
                            Text("₺${widget.product.price.toStringAsFixed(2)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // AÇIKLAMA
                      const Text("Ürün Açıklaması", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                      const SizedBox(height: 8),
                      Text(
                        widget.product.description.isNotEmpty ? widget.product.description : "Bu ürün doğanın saf güzellikleriyle özenle hazırlanmıştır.",
                        style: const TextStyle(fontSize: 13, color: Color(0xFF706B65), height: 1.5),
                      ),
                      const SizedBox(height: 24),

                      // --- YORUMLAR BAŞLIĞI VE YORUM YAP BUTONU ---
                      // YORUMLAR BAŞLIĞI VE DURUMA GÖRE BUTON
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Müşteri Yorumları", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),

                          // Satın alan ve henüz yorum yapmamış kullanıcılara "Değerlendir" butonu göster
                          if (_reviewPermission != null && _reviewPermission!.canReview)
                            TextButton.icon(
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              onPressed: _showAddReviewDialog,
                              icon: const Icon(Icons.rate_review_outlined, size: 16, color: Color(0xFF839577)),
                              label: const Text("Değerlendir", style: TextStyle(color: Color(0xFF839577), fontWeight: FontWeight.bold)),
                            )
                          else if (_reviewPermission != null && _reviewPermission!.alreadyReviewed)
                            const Text("✅ Değerlendirdiniz", style: TextStyle(fontSize: 11, color: Color(0xFF839577), fontWeight: FontWeight.bold))
                          else if (_reviewPermission != null && !_reviewPermission!.hasPurchased)
                              const Text("🔒 Satın alanlar değerlendirebilir", style: TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // YORUMLAR LİSTESİ
                      _isLoadingReviews
                          ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Color(0xFF839577))))
                          : _reviews.isEmpty
                          ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                        child: const Text("Bu ürün için henüz yorum yapılmamış. İlk yorumu siz yapın! 🌿", style: TextStyle(color: Colors.grey, fontSize: 13)),
                      )
                          : Column(
                        children: _reviews.map((rev) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 5)],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 12,
                                          backgroundColor: const Color(0xFFF4F1EA),
                                          child: const Icon(Icons.person, size: 14, color: Color(0xFF839577)),
                                        ),
                                        const SizedBox(width: 8),
                                        const Text("Kullanıcı", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF36312E))),
                                      ],
                                    ),
                                    Row(
                                      children: List.generate(5, (idx) {
                                        return Icon(idx < rev.rating ? Icons.star : Icons.star_border, color: Colors.amber, size: 14);
                                      }),
                                    ),
                                  ],
                                ),
                                if (rev.comment != null && rev.comment!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(rev.comment!, style: const TextStyle(fontSize: 12, color: Color(0xFF706B65), height: 1.4)),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // SABİT ALT SEPETE EKLE BUTONU
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -4))],
              ),
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  onPressed: widget.product.stock > 0 && !_isLoading ? _addToCart : null,
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Sepete Ekle", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}