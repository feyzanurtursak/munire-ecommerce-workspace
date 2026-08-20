class Order {
  final int id;
  final double totalAmount;
  final String status;
  final String shippingAddress;
  final String? trackingNumber;
  final String? shippingCompany;
  final String createdAt;

  Order({
    required this.id,
    required this.totalAmount,
    required this.status,
    required this.shippingAddress,
    this.trackingNumber,
    this.shippingCompany,
    required this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      totalAmount: (json['total_amount'] as num).toDouble(),
      status: json['status'],
      shippingAddress: json['shipping_address'],
      trackingNumber: json['tracking_number'],
      shippingCompany: json['shipping_company'],
      createdAt: json['created_at'] ?? '',
    );
  }
}