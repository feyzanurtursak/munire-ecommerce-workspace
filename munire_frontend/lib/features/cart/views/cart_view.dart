import 'package:flutter/material.dart';
import '../services/cart_service.dart';
import '../../orders/views/order_view.dart';
import '../../../core/constants/api_constants.dart';
import '../services/coupon_service.dart';
import '../../../core/theme/theme_provider.dart';

class CartView extends StatefulWidget {
  const CartView({Key? key}) : super(key: key);

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  final CartService _cartService = CartService();
  final CouponService _couponService = CouponService();
  final TextEditingController _couponController = TextEditingController();

  bool _isLoading = true;
  List<dynamic> _cartItems = [];
  double _subTotal = 0.0;

  // Kupon state
  double _discount = 0.0;
  String? _appliedCouponCode;
  bool _isCouponLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchCart();
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _fetchCart() async {
    setState(() => _isLoading = true);
    try {
      final cartData = await _cartService.getCart();
      setState(() {
        _cartItems = cartData['items'] ?? [];
        _subTotal = _cartItems.fold(0.0, (sum, item) => sum + ((item['product']['price'] ?? 0.0) * (item['quantity'] ?? 1)));
        _discount = 0.0;
        _appliedCouponCode = null;
        _couponController.clear();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;

    setState(() => _isCouponLoading = true);
    try {
      final result = await _couponService.applyCoupon(code);
      setState(() {
        _discount = result.discountAmount;
        _appliedCouponCode = result.code;
        _isCouponLoading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Kupon uygulandı! ₺${_discount.toStringAsFixed(2)} indirim kazanıldı. 🌿"),
          backgroundColor: const Color(0xFF839577),
        ),
      );
    } catch (e) {
      setState(() => _isCouponLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    }
  }

  void _removeCoupon() {
    setState(() {
      _discount = 0.0;
      _appliedCouponCode = null;
      _couponController.clear();
    });
  }

  Future<void> _updateQuantity(int itemId, int currentQuantity, int delta) async {
    final newQuantity = currentQuantity + delta;
    if (newQuantity <= 0) {
      _removeItem(itemId);
      return;
    }
    try {
      await _cartService.updateCartItemQuantity(itemId, newQuantity);
      _fetchCart();
    } catch (_) {}
  }

  Future<void> _removeItem(int itemId) async {
    final success = await _cartService.removeFromCart(itemId);
    if (success) _fetchCart();
  }

  void _proceedToCheckout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderView(
          couponCode: _appliedCouponCode,
        ),
      ),
    ).then((_) => _fetchCart());
  }

  double get _finalTotal => (_subTotal - _discount).clamp(0, double.infinity);

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppColors.text(context)), onPressed: () => Navigator.pop(context)),
        title: Text("Sepetim", style: TextStyle(color: AppColors.text(context), fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _cartItems.isEmpty
          ? Center(child: Text("Sepetiniz boş 🌿", style: TextStyle(fontSize: 16, color: AppColors.subtext(context))))
          : Column(
        children: [
          // --- ÜST KARGO BİLGİ KARTI ---
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: isDark ? Colors.white12 : Colors.grey[300]!),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.local_shipping_outlined, size: 18, color: AppColors.text(context)),
                const SizedBox(width: 8),
                Text("2000₺ üzeri kargo bedava", style: TextStyle(fontSize: 12, color: AppColors.text(context), fontWeight: FontWeight.w500)),
              ],
            ),
          ),

          // --- SEPET ÜRÜNLERİ LİSTESİ ---
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _cartItems.length,
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                final product = item['product'] ?? {};
                final int quantity = item['quantity'] ?? 1;
                final int itemId = item['id'];
                final images = product['images'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 70,
                          height: 70,
                          color: isDark ? const Color(0xFF283029) : const Color(0xFFF4F1EA),
                          child: (images != null && images is List && images.isNotEmpty)
                              ? Image.network('${ApiConstants.baseUrl}${images[0]}', fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.spa, color: Color(0xFF839577)))
                              : const Icon(Icons.spa, color: Color(0xFF839577)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(product['name'] ?? 'Ürün', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text(context)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey), onPressed: () => _removeItem(itemId)),
                              ],
                            ),
                            Text("Doğal Ürünler", style: TextStyle(fontSize: 11, color: AppColors.subtext(context))),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () => _updateQuantity(itemId, quantity, -1),
                                      child: CircleAvatar(radius: 12, backgroundColor: isDark ? Colors.white12 : Colors.grey[200], child: Icon(Icons.remove, size: 14, color: AppColors.text(context))),
                                    ),
                                    Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text("$quantity", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context)))),
                                    InkWell(
                                      onTap: () => _updateQuantity(itemId, quantity, 1),
                                      child: CircleAvatar(radius: 12, backgroundColor: isDark ? Colors.white12 : Colors.grey[200], child: Icon(Icons.add, size: 14, color: AppColors.text(context))),
                                    ),
                                  ],
                                ),
                                Text("₺${((product['price'] ?? 0.0) * quantity).toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF839577))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // --- KUPON & ÖZET BÖLÜMÜ ---
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.card(context),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 10, offset: const Offset(0, -4))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_appliedCouponCode == null)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _couponController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: "İndirim Kodu Girin",
                            filled: true,
                            fillColor: AppColors.chipBg(context),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                        onPressed: _isCouponLoading ? null : _applyCoupon,
                        child: _isCouponLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("Uygula", style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Kupon: $_appliedCouponCode (-₺${_discount.toStringAsFixed(2)})", style: const TextStyle(color: Color(0xFF839577), fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close, size: 18, color: Colors.red), onPressed: _removeCoupon),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Toplam Tutar:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                    Text("₺${_finalTotal.toStringAsFixed(2)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF839577))),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2C402E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                    onPressed: _proceedToCheckout,
                    child: const Text("Siparişi Tamamla", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
