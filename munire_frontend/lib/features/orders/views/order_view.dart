import 'package:flutter/material.dart';
import '../services/order_service.dart';
import '../../cart/services/cart_service.dart';
import '../../orders/views/order_list_view.dart';

// Tema renkleri (cart_view.dart ile aynı palet)
const _kDarkGreen = Color(0xFF2C402E);
const _kCream = Color(0xFFF9F6F0);
const _kSecondaryText = Color(0xFF6B705C);

class OrderView extends StatefulWidget {
  const OrderView({super.key});

  @override
  State<OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<OrderView> {
  final TextEditingController _addressController = TextEditingController();
  final OrderService _orderService = OrderService();
  final CartService _cartService = CartService();

  bool _isLoadingCart = true;
  bool _isSubmitting = false;
  List<dynamic> _cartItems = [];
  double _subTotal = 0.0;

  @override
  void initState() {
    super.initState();
    _loadCartSummary();
  }

  // Sipariş oluşturmadan önce kullanıcıya ne satın aldığını özetle göstermek
  // için sepeti burada da çekiyoruz (backend zaten toplamı sepetten
  // hesaplıyor, bu sadece kullanıcıya gösterim amaçlı).
  Future<void> _loadCartSummary() async {
    setState(() => _isLoadingCart = true);
    try {
      final cartData = await _cartService.getCart();
      final items = cartData['items'] ?? [];
      setState(() {
        _cartItems = items;
        _subTotal = _cartItems.fold(
          0.0,
              (sum, item) =>
          sum + ((item['product']['price'] ?? 0.0) * (item['quantity'] ?? 1)),
        );
        _isLoadingCart = false;
      });
    } catch (e) {
      setState(() => _isLoadingCart = false);
    }
  }

  void _submitOrder() async {
    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen teslimat adresi giriniz!')),
      );
      return;
    }
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sepetiniz boş, sipariş oluşturulamaz.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final order = await _orderService.createOrder(_addressController.text.trim());
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Siparişiniz alındı! Sipariş No: #${order.id}'),
          backgroundColor: _kDarkGreen,
        ),
      );

      // Siparişi tamamladıktan sonra doğrudan Siparişlerim ekranına yönlendir
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const OrdersListView()),
            (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kCream,
      appBar: AppBar(
        title: const Text('Siparişi Tamamla'),
        backgroundColor: _kDarkGreen,
        foregroundColor: Colors.white,
      ),
      body: _isLoadingCart
          ? const Center(child: CircularProgressIndicator(color: _kDarkGreen))
          : SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Sipariş Özeti',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _kDarkGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildOrderSummaryCard(),
                  const SizedBox(height: 24),
                  const Text(
                    'Teslimat Adresi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _kDarkGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _addressController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText:
                      'Adresinizi mahalle, sokak, kapı no ve il/ilçe şeklinde giriniz...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummaryCard() {
    if (_cartItems.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Sepetiniz boş.', style: TextStyle(color: _kSecondaryText)),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: _cartItems.map((item) {
          final product = item['product'] ?? {};
          final int quantity = item['quantity'] ?? 1;
          final double price = (product['price'] ?? 0.0).toDouble();
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${product['name'] ?? 'Ürün'}  x$quantity',
                    style: const TextStyle(color: _kDarkGreen),
                  ),
                ),
                Text(
                  '${(price * quantity).toStringAsFixed(2)} TL',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _kDarkGreen,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Toplam Tutar:', style: TextStyle(fontSize: 16, color: _kSecondaryText)),
              Text(
                '${_subTotal.toStringAsFixed(2)} TL',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kDarkGreen),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kDarkGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
                  : const Text('Siparişi Onayla ve Tamamla', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}