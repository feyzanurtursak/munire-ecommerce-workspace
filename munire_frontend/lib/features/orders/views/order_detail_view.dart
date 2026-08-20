import 'package:flutter/material.dart';
import 'package:munire_frontend/core/constants/api_constants.dart';
import '../models/order_model.dart';
import '../services/order_service.dart' hide Order;

const _kDarkGreen = Color(0xFF2C402E);
const _kCream = Color(0xFFF9F6F0);
const _kSecondaryText = Color(0xFF6B705C);
const _kLightGreen = Color(0xFFE3EAD8);

class OrderDetailView extends StatefulWidget {
  final int orderId;
  const OrderDetailView({super.key, required this.orderId});

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> {
  final OrderService _orderService = OrderService();
  late Future<Order> _orderFuture;

  @override
  void initState() {
    super.initState();
    _orderFuture = _orderService.getOrderDetail(widget.orderId);
  }

  // ApiConstants.baseUrl API endpoint'lerinin kök adresi (örn. http://x.x.x.x:8000).
  // Ürün görselleri static/uploads altında saklandığı için (bkz. models.py
  // ProductImage.image_url) backend'den gelen göreli yolu bu kökle birleştiriyoruz.
  // image_url zaten tam http(s) linkiyse olduğu gibi kullanıyoruz.
  String? _resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    final base = ApiConstants.baseUrl.replaceAll(RegExp(r'/api/?$'), '');
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kCream,
      appBar: AppBar(
        title: Text('Sipariş #${widget.orderId}'),
        backgroundColor: _kDarkGreen,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Order>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: _kDarkGreen));
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Text(
                'Sipariş yüklenemedi.\n${snapshot.error ?? ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kSecondaryText),
              ),
            );
          }

          final order = snapshot.data!;
          final statusInfo = OrderStatusInfo.fromStatus(order.status);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildStatusCard(statusInfo, order),
              const SizedBox(height: 16),
              const Text('Ürünler', style: TextStyle(fontWeight: FontWeight.bold, color: _kDarkGreen, fontSize: 15)),
              const SizedBox(height: 8),
              ...order.items.map((item) => _buildItemTile(item)),
              const SizedBox(height: 16),
              _buildAddressCard(order),
              const SizedBox(height: 16),
              _buildTotalCard(order),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(OrderStatusInfo statusInfo, Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _kLightGreen, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.local_shipping_outlined, color: Color(statusInfo.colorValue)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(statusInfo.label, style: TextStyle(fontWeight: FontWeight.bold, color: Color(statusInfo.colorValue))),
                if (order.trackingNumber != null && order.trackingNumber!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${order.shippingCompany ?? 'Kargo'} • Takip No: ${order.trackingNumber}',
                      style: const TextStyle(color: _kDarkGreen, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile(OrderItem item) {
    final imageUrl = _resolveImageUrl(item.product?.imageUrl);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageUrl != null
                ? Image.network(
              imageUrl,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallbackThumb(),
            )
                : _fallbackThumb(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item.product?.name ?? 'Ürün #${item.productId}',
              style: const TextStyle(color: _kDarkGreen, fontWeight: FontWeight.w600),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('x${item.quantity}', style: const TextStyle(color: _kSecondaryText, fontSize: 12)),
              Text(
                '${(item.price * item.quantity).toStringAsFixed(2)} TL',
                style: const TextStyle(color: _kDarkGreen, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fallbackThumb() {
    return Container(
      width: 54,
      height: 54,
      color: _kLightGreen,
      child: const Icon(Icons.spa_outlined, color: _kDarkGreen),
    );
  }

  Widget _buildAddressCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Teslimat Adresi', style: TextStyle(fontWeight: FontWeight.bold, color: _kDarkGreen)),
          const SizedBox(height: 6),
          Text(order.shippingAddress, style: const TextStyle(color: _kSecondaryText)),
        ],
      ),
    );
  }

  Widget _buildTotalCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _kDarkGreen, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Toplam Tutar', style: TextStyle(color: Colors.white70)),
          Text(
            '${order.totalAmount.toStringAsFixed(2)} TL',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}