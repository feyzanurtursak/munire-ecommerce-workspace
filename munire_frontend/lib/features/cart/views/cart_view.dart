import 'package:flutter/material.dart';
import '../services/cart_service.dart';
import '../../orders/views/order_view.dart';
import '../../../core/constants/api_constants.dart';
import '../services/coupon_service.dart';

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
        // Sepet değişince kupon indirimini sıfırla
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
      if (!mounted) return;
      setState(() {
        _discount = result.discountAmount;
        _appliedCouponCode = result.code;
        _isCouponLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.detail), backgroundColor: const Color(0xFF839577)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCouponLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: Colors.red),
      );
    }
  }

  void _removeCoupon() {
    setState(() {
      _discount = 0.0;
      _appliedCouponCode = null;
      _couponController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Kupon kaldırıldı"), backgroundColor: Colors.orange),
    );
  }

  void _removeItem(int itemId) async {
    try {
      await _cartService.removeFromCart(itemId);
      _fetchCart();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  void _updateQuantity(int itemId, int currentQuantity, int change) async {
    if (currentQuantity + change <= 0) {
      _removeItem(itemId);
    } else {
      try {
        await _cartService.updateCartItemQuantity(itemId, currentQuantity + change);
        _fetchCart();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Miktar güncellenemedi: $e')));
      }
    }
  }

  void _handleCheckout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderView(couponCode: _appliedCouponCode),
      ),
    ).then((_) => _fetchCart());
  }

  double get _finalTotal => (_subTotal - _discount).clamp(0, double.infinity);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)), onPressed: () => Navigator.pop(context)),
        title: const Text("Sepetim", style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _cartItems.isEmpty
          ? const Center(child: Text("Sepetiniz boş 🌿", style: TextStyle(fontSize: 16, color: Color(0xFF706B65))))
          : Column(
        children: [
          // --- ÜST KARGO BİLGİ KARTI ---
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.local_shipping_outlined, size: 18, color: Color(0xFF36312E)),
                SizedBox(width: 8),
                Text("2000₺ üzeri kargo bedava", style: TextStyle(fontSize: 12, color: Color(0xFF36312E), fontWeight: FontWeight.w500)),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 70,
                          height: 70,
                          color: const Color(0xFFF4F1EA),
                          child: (images != null && images is List && images.isNotEmpty)
                              ? Image.network('${ApiConstants.baseUrl}${images[0]['image_url']}', fit: BoxFit.cover)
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
                                Expanded(child: Text(product['name'] ?? 'Ürün', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey), onPressed: () => _removeItem(itemId)),
                              ],
                            ),
                            const Text("Doğal Ürünler", style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () => _updateQuantity(itemId, quantity, -1),
                                      child: CircleAvatar(radius: 12, backgroundColor: Colors.grey[200], child: const Icon(Icons.remove, size: 14, color: Color(0xFF36312E))),
                                    ),
                                    Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text("$quantity", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                                    InkWell(
                                      onTap: () => _updateQuantity(itemId, quantity, 1),
                                      child: CircleAvatar(radius: 12, backgroundColor: Colors.grey[200], child: const Icon(Icons.add, size: 14, color: Color(0xFF36312E))),
                                    ),
                                  ],
                                ),
                                Text("₺${((product['price'] ?? 0.0) * quantity).toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E))),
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

          // --- ALT ÖZET KARTI (KUPON + FİYAT + BUTON) ---
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, -5))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                // 🎟️ KUPON GİRİŞ ALANI
                if (_appliedCouponCode == null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _couponController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: "Kupon kodunuzu girin",
                            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                            filled: true,
                            fillColor: const Color(0xFFF4F1EA),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                            prefixIcon: const Icon(Icons.confirmation_number_outlined, size: 18, color: Color(0xFF839577)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF839577),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                          ),
                          onPressed: _isCouponLoading ? null : _applyCoupon,
                          child: _isCouponLoading
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("Uygula", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  // ✅ UYGULANAN KUPON BİLGİSİ
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF839577), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "\"$_appliedCouponCode\" kuponu uygulandı!",
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF36312E)),
                          ),
                        ),
                        InkWell(
                          onTap: _removeCoupon,
                          child: const Icon(Icons.close, size: 18, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // --- FİYAT ÖZETİ ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Ara Toplam", style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text("₺${_subTotal.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("İndirim", style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(
                      _discount > 0 ? "-₺${_discount.toStringAsFixed(2)}" : "-₺0.00",
                      style: TextStyle(fontWeight: FontWeight.bold, color: _discount > 0 ? Colors.green : const Color(0xFF36312E)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Kargo", style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(_subTotal >= 2000 ? "Ücretsiz" : "₺49.90", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Toplam", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                    Text(
                      "₺${(_finalTotal + (_subTotal >= 2000 ? 0 : 49.90)).toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF36312E)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
                    onPressed: _cartItems.isEmpty ? null : _handleCheckout,
                    child: const Text("Sepeti Onayla", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}