// Bir sipariş kalemindeki ürünün özet bilgisi (ad + ilk görsel)
class OrderItemProduct {
  final int id;
  final String name;
  final String? imageUrl;

  OrderItemProduct({
    required this.id,
    required this.name,
    this.imageUrl,
  });

  factory OrderItemProduct.fromJson(Map<String, dynamic> json) {
    String? img;
    final images = json['images'];
    if (images is List && images.isNotEmpty) {
      img = images.first['image_url'];
    }
    return OrderItemProduct(
      id: json['id'],
      name: json['name'] ?? 'Ürün',
      imageUrl: img,
    );
  }
}

class OrderItem {
  final int id;
  final int productId;
  final int quantity;
  final double price; // sipariş anındaki birim fiyat
  final OrderItemProduct? product;

  OrderItem({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.price,
    this.product,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'],
      productId: json['product_id'],
      quantity: json['quantity'],
      price: (json['price'] as num).toDouble(),
      product: json['product'] != null
          ? OrderItemProduct.fromJson(json['product'])
          : null,
    );
  }
}

class Order {
  final int id;
  final double totalAmount;
  final String status;
  final String shippingAddress;
  final String? trackingNumber;
  final String? shippingCompany;
  final String createdAt;
  final String? userEmail;
  final String? userName;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.totalAmount,
    required this.status,
    required this.shippingAddress,
    this.trackingNumber,
    this.shippingCompany,
    required this.createdAt,
    this.userEmail,
    this.userName,
    this.items = const [],
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    String? email;
    String? name;
    if (json['user'] != null && json['user'] is Map) {
      final userMap = json['user'];
      email = userMap['email'];
      final fName = userMap['first_name'] ?? '';
      final lName = userMap['last_name'] ?? '';
      name = '$fName $lName'.trim();
      if (name.isEmpty) name = email;
    }

    return Order(
      id: json['id'],
      totalAmount: (json['total_amount'] as num).toDouble(),
      status: json['status'],
      shippingAddress: json['shipping_address'],
      trackingNumber: json['tracking_number'],
      shippingCompany: json['shipping_company'],
      createdAt: json['created_at'] ?? '',
      userEmail: email,
      userName: name,
      items: json['items'] is List
          ? (json['items'] as List)
          .map((e) => OrderItem.fromJson(e))
          .toList()
          : [],
    );
  }

  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);
}

// Sipariş durumunu Türkçe etikete ve renge çeviren yardımcı sınıf.
// Backend'de status alanı serbest string olduğu için (pending/completed/
// cancelled/shipped vb.) burada merkezi bir eşleme tutuyoruz.
class OrderStatusInfo {
  final String label;
  final int colorValue; // Color(...) ile kullanılmak üzere ARGB int

  const OrderStatusInfo(this.label, this.colorValue);

  static OrderStatusInfo fromStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const OrderStatusInfo('Beklemede', 0xFFB8860B); // koyu sarı
      case 'preparing':
      case 'hazirlaniyor':
        return const OrderStatusInfo('Hazırlanıyor', 0xFF3E6BB0); // mavi
      case 'shipped':
      case 'kargoda':
        return const OrderStatusInfo('Kargoda', 0xFF3E6BB0); // mavi
      case 'completed':
      case 'delivered':
        return const OrderStatusInfo('Teslim Edildi', 0xFF2C7A3D); // yeşil
      case 'cancelled':
      case 'iptal':
        return const OrderStatusInfo('İptal Edildi', 0xFFC0392B); // kırmızı
      default:
        return OrderStatusInfo(status, 0xFF6B705C);
    }
  }
}