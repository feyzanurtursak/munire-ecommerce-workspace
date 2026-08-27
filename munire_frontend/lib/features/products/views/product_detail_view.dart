import 'package:flutter/material.dart';
import '../../cart/views/cart_view.dart';
import '../models/product_model.dart';
import '../../cart/services/cart_service.dart';
import '../services/wishlist_service.dart';
import '../services/product_service.dart';
import '../services/review_service.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/theme/theme_provider.dart';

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

  int _quantity = 1;
  int _currentImageIndex = 0;
  bool _isLoading = false;
  bool _isFavorite = false;

  List<ReviewModel> _reviews = [];
  double _averageRating = 5.0;
  bool _isLoadingReviews = true;
  ReviewPermission? _reviewPermission;

  List<ProductModel> _relatedProducts = [];
  bool _isLoadingRelated = true;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
    _fetchReviews();
    _fetchRelatedProducts();
  }

  Future<void> _fetchReviews() async {
    setState(() => _isLoadingReviews = true);
    final reviews = await _reviewService.getProductReviews(widget.product.id);
    double avg = 5.0;
    if (reviews.isNotEmpty) {
      int sum = reviews.fold(0, (prev, element) => prev + element.rating);
      avg = sum / reviews.length;
    }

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

  Future<void> _fetchRelatedProducts() async {
    try {
      final list = await _productService.getProductsByCategory(widget.product.categoryId);
      if (mounted) {
        setState(() {
          _relatedProducts = list.where((p) => p.id != widget.product.id).take(6).toList();
          _isLoadingRelated = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingRelated = false);
    }
  }

  Future<void> _checkIfFavorite() async {
    try {
      List<ProductModel> wishlist = await _wishlistService.getWishlist();
      if (mounted) {
        setState(() {
          _isFavorite = wishlist.any((item) => item.id == widget.product.id);
        });
      }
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
          content: const Text("Ürün sepetinize eklendi 🌿"),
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

  void _showAddReviewDialog() {
    int selectedRating = 5;
    final TextEditingController commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.card(context),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Row(
                children: [
                  Icon(Icons.rate_review_outlined, color: Color(0xFF839577)),
                  SizedBox(width: 8),
                  Text("Değerlendirme Yap", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Ürünümüze verdiğiniz puanı seçiniz:", style: TextStyle(fontSize: 13, color: AppColors.subtext(context))),
                  const SizedBox(height: 12),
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
                        onPressed: () => setDialogState(() => selectedRating = starValue),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Ürün hakkındaki düşüncelerinizi yazın...",
                      filled: true,
                      fillColor: AppColors.chipBg(context),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                  onPressed: () async {
                    try {
                      await _reviewService.addReview(widget.product.id, selectedRating, commentController.text.trim());
                      if (!mounted) return;
                      Navigator.pop(context);
                      _fetchReviews();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Yorumunuz iletildi! ⭐"), backgroundColor: Color(0xFF839577)));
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
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ÇOKLU GÖRSEL GALERİSİ (SWIPEABLE SLIDER)
                Stack(
                  children: [
                    Container(
                      height: 380,
                      width: double.infinity,
                      decoration: const BoxDecoration(borderRadius: BorderRadius.vertical(bottom: Radius.circular(140))),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(140)),
                        child: widget.product.images.isNotEmpty
                            ? Stack(
                          children: [
                            PageView.builder(
                              itemCount: widget.product.images.length,
                              onPageChanged: (idx) => setState(() => _currentImageIndex = idx),
                              itemBuilder: (context, index) {
                                final imgPath = widget.product.images[index];
                                final fullUrl = imgPath.startsWith('http') ? imgPath : '${ApiConstants.baseUrl}$imgPath';
                                return Image.network(
                                  fullUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => Container(
                                    color: isDark ? const Color(0xFF283029) : const Color(0xFFE8E4D9),
                                    child: const Icon(Icons.spa, size: 80, color: Color(0xFF839577)),
                                  ),
                                );
                              },
                            ),
                            // SAYFA NOKTALARI (● ○ ○)
                            if (widget.product.images.length > 1)
                              Positioned(
                                bottom: 20,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(widget.product.images.length, (idx) {
                                    bool isSelected = _currentImageIndex == idx;
                                    return AnimatedContainer(
                                      duration: const Duration(milliseconds: 250),
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      width: isSelected ? 18 : 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: isSelected ? const Color(0xFF839577) : Colors.white.withOpacity(0.6),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                          ],
                        )
                            : Container(
                          color: isDark ? const Color(0xFF283029) : const Color(0xFFE8E4D9),
                          child: const Icon(Icons.spa, size: 80, color: Color(0xFF839577)),
                        ),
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
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.text(context), fontFamily: 'Serif'),
                      ),
                      const SizedBox(height: 6),

                      // PUAN KARTI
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
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text(context), fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          Text("(${_reviews.length} Değerlendirme)", style: TextStyle(color: AppColors.subtext(context), fontSize: 12)),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // FİYAT ALANI
                      Row(
                        children: [
                          Text(
                            "₺${widget.product.price.toStringAsFixed(2)}",
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF839577)),
                          ),
                          if (widget.product.oldPrice != null && widget.product.oldPrice! > widget.product.price) ...[
                            const SizedBox(width: 12),
                            Text(
                              "₺${widget.product.oldPrice!.toStringAsFixed(2)}",
                              style: TextStyle(fontSize: 16, decoration: TextDecoration.lineThrough, color: AppColors.subtext(context)),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 20),

                      // AÇIKLAMA
                      Text("Ürün Açıklaması", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                      const SizedBox(height: 8),
                      Text(
                        widget.product.description ?? "Bu ürün için detaylı açıklama bulunmamaktadır.",
                        style: TextStyle(fontSize: 14, color: AppColors.subtext(context), height: 1.5),
                      ),

                      const SizedBox(height: 24),

                      // DEĞERLENDİRMELER
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Müşteri Yorumları", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                          TextButton.icon(
                            onPressed: _showAddReviewDialog,
                            icon: const Icon(Icons.rate_review_outlined, size: 16, color: Color(0xFF839577)),
                            label: const Text("Yorum Yap", style: TextStyle(color: Color(0xFF839577), fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (_isLoadingReviews)
                        const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
                      else if (_reviews.isEmpty)
                        Text("Henüz değerlendirme yapılmamış. İlk yorumu siz yapın! 🌿", style: TextStyle(fontSize: 13, color: AppColors.subtext(context)))
                      else
                        ..._reviews.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(16)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ...List.generate(5, (i) => Icon(i < r.rating ? Icons.star : Icons.star_border, color: Colors.amber, size: 14)),
                                  const Spacer(),
                                  Text(r.userName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.text(context))),
                                ],
                              ),
                              if (r.comment != null && r.comment!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(r.comment!, style: TextStyle(fontSize: 13, color: AppColors.text(context))),
                              ],
                            ],
                          ),
                        )),

                      const SizedBox(height: 24),

                      // BENZER ÜRÜNLER
                      if (_relatedProducts.isNotEmpty) ...[
                        Text("Benzer Ürünler", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 190,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _relatedProducts.length,
                            itemBuilder: (context, index) {
                              final related = _relatedProducts[index];
                              return GestureDetector(
                                onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ProductDetailView(product: related))),
                                child: Container(
                                  width: 130,
                                  margin: const EdgeInsets.only(right: 12),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(16)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          height: 100,
                                          width: double.infinity,
                                          color: isDark ? const Color(0xFF283029) : const Color(0xFFF4F1EA),
                                          child: related.images.isNotEmpty
                                              ? Image.network(related.images[0].startsWith('http') ? related.images[0] : '${ApiConstants.baseUrl}${related.images[0]}', fit: BoxFit.cover)
                                              : const Icon(Icons.spa, color: Color(0xFF839577)),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(related.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.text(context)), maxLines: 1),
                                      const SizedBox(height: 2),
                                      Text("₺${related.price.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF839577))),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ALT SEPETE EKLEME BARI
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 15, offset: const Offset(0, -4))],
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(color: AppColors.chipBg(context), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        IconButton(icon: const Icon(Icons.remove, size: 18), onPressed: () => setState(() => _quantity > 1 ? _quantity-- : null)),
                        Text("$_quantity", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.text(context))),
                        IconButton(icon: const Icon(Icons.add, size: 18), onPressed: () => setState(() => _quantity++)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                        onPressed: _isLoading ? null : _addToCart,
                        icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                        label: const Text("Sepete Ekle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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
