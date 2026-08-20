import 'package:flutter/material.dart';
import '../services/cart_service.dart';
import '../../orders/views/order_view.dart';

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

  // Backend'den sepeti çek
  Future<void> _fetchCart() async {
    setState(() => _isLoading = true);
    try {
      final cartData = await _cartService.getCart();
      setState(() {
        _cartItems = cartData['items'] ?? [];
        // Toplam tutarı backend'den gelen verilere göre hesaplıyoruz
        _subTotal = _cartItems.fold(0.0, (sum, item) => sum + ((item['product']['price'] ?? 0.0) * (item['quantity'] ?? 1)));
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // Ürünü sepetten silme
  void _removeItem(int itemId) async {
    try {
      await _cartService.removeFromCart(itemId);
      _fetchCart(); // Listeyi güncelle
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    }
  }

  // Miktar Güncelleme (Arttırma / Azaltma / Silme)
  void _updateQuantity(int itemId, int currentQuantity, int change) async {
    // Eğer adet 1 ise ve eksiye basıldıysa, ürünü direkt sepetten sil
    if (currentQuantity + change <= 0) {
      _removeItem(itemId);
    } else {
      // Aksi takdirde miktarı güncelle
      try {
        await _cartService.updateCartItemQuantity(itemId, currentQuantity + change);
        _fetchCart();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Miktar güncellenemedi: $e')),
        );
      }
    }
  }

  void _handleCheckout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OrderView(),
      ),
    ).then((_) {
      // Sipariş ekranından dönünce sepeti yenile
      _fetchCart();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Kargo Bedava Kampanya Mantığı (2000 TL barajı)
    double freeShippingTarget = 2000.0;
    double remaining = freeShippingTarget - _subTotal;
    double progress = (_subTotal / freeShippingTarget).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C402E),
        title: const Text("Sepetim", style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2C402E)))
          : _cartItems.isEmpty
          ? const Center(
        child: Text(
          "Sepetiniz boş 🌿",
          style: TextStyle(fontSize: 16, color: Color(0xFF6B705C)),
        ),
      )
          : Column(
        children: [
          // Kargo Bedava İlerleme Çubuğu (2000 TL Kampanya Barı)
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFFE3EAD8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Kargo Bedava (2000 TL ve Üzeri)",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C402E),
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      remaining > 0
                          ? "${remaining.toStringAsFixed(2)} TL kaldı"
                          : "Kargo Bedava! 🎉",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C402E),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white,
                  color: const Color(0xFF2C402E),
                  minHeight: 8,
                ),
              ],
            ),
          ),

          // Sepet Ürünleri Dinamik Listesi
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cartItems.length,
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                final product = item['product'] ?? {};
                final int quantity = item['quantity'] ?? 1;
                final int itemId = item['id'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4EC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.spa_outlined, color: Color(0xFF2C402E)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product['name'] ?? 'Ürün',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2C402E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${product['price']} TL",
                              style: const TextStyle(
                                color: Color(0xFF6B705C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // --- ARTTIRMA VE AZALTMA BUTONLU ADET ALANI ---
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Eksi Butonu (-)
                                InkWell(
                                  onTap: () => _updateQuantity(itemId, quantity, -1),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0F4EC),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(Icons.remove, size: 14, color: Color(0xFF2C402E)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Adet Göstergesi
                                Text(
                                  "$quantity",
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2C402E),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Artı Butonu (+)
                                InkWell(
                                  onTap: () => _updateQuantity(itemId, quantity, 1),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0F4EC),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(Icons.add, size: 14, color: Color(0xFF2C402E)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Ürünü Sepetten Silme Butonu
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: () => _removeItem(itemId),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Alt Özet ve Siparişi Tamamla Alanı
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Toplam Tutar:", style: TextStyle(fontSize: 16, color: Color(0xFF6B705C))),
                    Text("${_subTotal.toStringAsFixed(2)} TL", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2C402E))),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _cartItems.isEmpty ? null : _handleCheckout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C402E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Siparişi Tamamla",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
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