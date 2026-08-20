class ProductModel {
  final int id;
  final String name;
  final String description;
  final double price;
  final double? oldPrice;
  final int stock;
  final int categoryId;
  final List<String> images;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.oldPrice,
    required this.stock,
    required this.categoryId,
    required this.images,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as int,
      name: json['name'] ?? '',
      description: json['description'] ?? json['desc'] ?? '',
      price: (json['price'] as num).toDouble(),
      oldPrice: json['old_price'] != null ? (json['old_price'] as num).toDouble() : null,
      stock: json['stock'] ?? 0,
      categoryId: json['category_id'] ?? 0,
      images: json['images'] != null
          ? List<String>.from(
        (json['images'] as List).map((x) {
          if (x is Map) {
            return x['image_url']?.toString() ?? '';
          }
          return x?.toString() ?? '';
        }).where((url) => url.isNotEmpty),
      )
          : [],
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'old_price': oldPrice,
      'stock': stock,
      'category_id': categoryId,
      'images': images.map((url) => {'image_url': url}).toList(),
    };
  }
}