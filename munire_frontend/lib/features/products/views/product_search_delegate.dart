import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../../../core/constants/api_constants.dart';
import 'product_detail_view.dart';

class ProductSearchDelegate extends SearchDelegate<ProductModel?> {
  final ProductService _productService;

  ProductSearchDelegate(this._productService);

  @override
  String get searchFieldLabel => "Ürün ara...";

  @override
  TextStyle? get searchFieldStyle => const TextStyle(
    color: Colors.white,
    fontSize: 16,
  );

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF2C402E), // Uygulamanın ana yeşil tonu
        iconTheme: IconThemeData(color: Colors.white),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.white60),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: Colors.white, fontSize: 18),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    // Arama kutusundaki metni temizleme butonu
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: Colors.white),
          onPressed: () {
            query = '';
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    // Geri dönme butonu
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: Colors.white),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchFutureBuilder();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    // Kullanıcı yazarken anlık sonuç göstermek istersen burayı aktif bırakabilirsin.
    // Eğer çok fazla istek gitmesini istemiyorsan sadece buildResults kullanabilirsin.
    if (query.isEmpty) {
      return const Center(
        child: Text(
          "Aramak istediğiniz ürün adını yazın",
          style: TextStyle(color: Color(0xFF6B705C)),
        ),
      );
    }
    return _buildSearchFutureBuilder();
  }

  // Ortak arama sonuçlarını getiren FutureBuilder
  Widget _buildSearchFutureBuilder() {
    return FutureBuilder<List<ProductModel>>(
      // Backend'deki arama endpoint'ine veya parametreli getProducts'a bağlanır
      future: _productService.searchProducts(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF2C402E)),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text("Bir hata oluştu: ${snapshot.error}"),
          );
        }

        final products = snapshot.data ?? [];

        if (products.isEmpty) {
          return const Center(
            child: Text(
              "Aradığınız kriterlere uygun ürün bulunamadı.",
              style: TextStyle(color: Color(0xFF6B705C)),
            ),
          );
        }

        return ListView.builder(
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: product.images.isNotEmpty
                    ? Image.network(
                  '${ApiConstants.baseUrl}${product.images[0]}',
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 50,
                      height: 50,
                      color: const Color(0xFFF0F4EC),
                      child: const Icon(Icons.spa_outlined, color: Color(0xFF2C402E)),
                    );
                  },
                )
                    : Container(
                  width: 50,
                  height: 50,
                  color: const Color(0xFFF0F4EC),
                  child: const Icon(Icons.spa_outlined, color: Color(0xFF2C402E)),
                ),
              ),
              title: Text(
                product.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C402E),
                ),
              ),
              subtitle: Text(
                "${product.price.toStringAsFixed(2)} TL",
                style: const TextStyle(color: Color(0xFF6B705C)),
              ),
              onTap: () {
                // Ürüne tıklandığında detay sayfasına git
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProductDetailView(product: product),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}