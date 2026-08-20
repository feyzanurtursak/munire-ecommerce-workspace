import 'package:flutter/material.dart';
import '../services/wishlist_service.dart';
import '../../products/models/product_model.dart';
import '../../products/views/product_detail_view.dart';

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
    setState(() {
      _wishlistItems = items;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C402E),
        title: const Text("Favorilerim 🌿", style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),

      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2C402E)))
          : _wishlistItems.isEmpty
          ? const Center(
        child: Text(
          "Henüz favorilere ürün eklemediniz.",
          style: TextStyle(color: Color(0xFF6B705C), fontSize: 16),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _wishlistItems.length,
        itemBuilder: (context, index) {
          final product = _wishlistItems[index];
          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3EAD8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.spa_outlined, color: Color(0xFF2C402E)),
              ),
              title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2C402E))),
              subtitle: Text("${product.price.toStringAsFixed(2)} TL", style: const TextStyle(color: Color(0xFF6B705C))),
              trailing: IconButton(
                icon: const Icon(Icons.favorite, color: Colors.redAccent),
                onPressed: () async {
                  await _wishlistService.toggleWishlist(product.id);
                  _fetchWishlist(); // Listeyi yenile
                },
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProductDetailView(product: product),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}