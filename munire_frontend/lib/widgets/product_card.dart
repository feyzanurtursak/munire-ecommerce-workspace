import 'package:flutter/material.dart';
import '../core/constants/api_constants.dart';

class ProductCard extends StatelessWidget {
  final dynamic product; // ProductModel bekleniyor (images: List<String>, price, name, oldPrice)

  const ProductCard({Key? key, required this.product}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool hasImage = (product.images as List).isNotEmpty;
    final String? imageUrl = hasImage ? '${ApiConstants.baseUrl}${product.images[0]}' : null;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ürün Görseli
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: imageUrl != null
                  ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                // Görsel yüklenirken gösterilecek şık bir yükleme animasyonu
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF2C402E)),
                  );
                },
                // Link hatalıysa veya internet yoksa uygulamanın çökmesini önleyen yedek simge
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[200],
                    child: const Center(
                      child: Icon(Icons.image_not_supported, color: Colors.grey, size: 40),
                    ),
                  );
                },
              )
                  : Container(
                color: const Color(0xFFF0F4EC),
                child: const Center(
                  child: Icon(Icons.spa_outlined, color: Color(0xFF2C402E), size: 40),
                ),
              ),
            ),
          ),
          // Ürün Bilgileri
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "${product.price} TL",
                  style: const TextStyle(color: Color(0xFF2C402E), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}