import 'package:flutter/material.dart';
import '../services/wishlist_service.dart';
import '../../products/models/product_model.dart';
import '../../products/views/product_detail_view.dart';
import '../../../core/theme/theme_provider.dart';

class WishlistView extends StatefulWidget {
  const WishlistView({Key? key}) : super(key: key);

  @override
  State<WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<WishlistView> {
  final WishlistService _wishlistService = WishlistService();
  bool _isLoading = true;
  List<ProductModel> _wishlistItems = [];

  @override
  void initState() {
    super.initState();
    _fetchWishlist();
  }

  Future<void> _fetchWishlist() async {
    setState(() => _isLoading = true);
    List<ProductModel> items = await _wishlistService.getWishlist();
    if (mounted) {
      setState(() {
        _wishlistItems = items;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.text(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Favorilerim", style: TextStyle(color: AppColors.text(context), fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _wishlistItems.isEmpty
          ? Center(child: Text("Henüz favorilere ürün eklemediniz. 🌿", style: TextStyle(color: AppColors.subtext(context), fontSize: 15)))
          : ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _wishlistItems.length,
        itemBuilder: (context, index) {
          final product = _wishlistItems[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 8)],
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isDark ? const Color(0xFF283029) : const Color(0xFFF4F1EA),
                child: const Icon(Icons.spa_outlined, color: Color(0xFF839577)),
              ),
              title: Text(product.name, style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text(context))),
              subtitle: Text("₺${product.price.toStringAsFixed(2)}", style: const TextStyle(color: Color(0xFF839577), fontWeight: FontWeight.bold)),
              trailing: IconButton(
                icon: const Icon(Icons.favorite, color: Colors.redAccent),
                onPressed: () async {
                  await _wishlistService.toggleWishlist(product.id);
                  _fetchWishlist();
                },
              ),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailView(product: product)));
              },
            ),
          );
        },
      ),
    );
  }
}
