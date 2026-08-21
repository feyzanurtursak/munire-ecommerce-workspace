import 'package:flutter/material.dart';
import '../services/cart_service.dart';
import '../../orders/views/order_view.dart';
import '../../../core/constants/api_constants.dart';

class CartView extends StatefulWidget {
  const CartView({Key? key}) : super(key: key);

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  final CartService _cartService = CartService();
  bool _isLoading = true;
  List<dynamic> _cartItems = [];
  double _subTotal = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchCart();
  }

  Future<void> _fetchCart() async {
    setState(() => _isLoading = true);
    try {
      final cartData = await _cartService.getCart();
      setState(() {
        _cartItems = cartData['items'] ?? [];
        _subTotal = _cartItems.fold(0.0, (sum, item) => sum + ((item['product']['price'] ?? 0.0) * (item['quantity'] ?? 1)));
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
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
    Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderView())).then((_) => _fetchCart());
  }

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
          // --- GÖRSEL 3: ÜST KARGO BİLGİ KARTI ---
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

          // --- GÖRSEL 3: DETAYLI ÖZET KARTI & BUTON ---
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
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Ara Toplam", style: TextStyle(color: Colors.grey, fontSize: 13)), Text("₺${_subTotal.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E)))]),
                const SizedBox(height: 8),
                const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("İndirim", style: TextStyle(color: Colors.grey, fontSize: 13)), Text("-₺0.00", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))]),
                const SizedBox(height: 8),
                const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Kargo", style: TextStyle(color: Colors.grey, fontSize: 13)), Text("Free", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E)))]),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Toplam", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                    Text("₺${_subTotal.toStringAsFixed(2)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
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