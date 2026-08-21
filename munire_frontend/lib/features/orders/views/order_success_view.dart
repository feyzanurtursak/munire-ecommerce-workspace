import 'package:flutter/material.dart';
import '../../products/views/home_view.dart';
import 'order_list_view.dart';

class OrderSuccessView extends StatelessWidget {
  final int orderId;
  final double totalAmount;

  const OrderSuccessView({
    Key? key,
    required this.orderId,
    required this.totalAmount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Yeşil Onay Dairesi ve İkonu
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F0E5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF839577),
                  size: 70,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "Siparişiniz Alındı! 🎉",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF36312E),
                  fontFamily: 'Serif',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Doğal ürünleriniz özenle hazırlanmak üzere işleme alındı.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),

              // Sipariş Özet Bilgi Kartı
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Sipariş Numarası", style: TextStyle(color: Colors.grey, fontSize: 13)),
                        Text("#MNR-$orderId", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Ödenen Tutar", style: TextStyle(color: Colors.grey, fontSize: 13)),
                        Text("₺${totalAmount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF839577), fontSize: 16)),
                      ],
                    ),
                    const Divider(height: 24),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Tahmini Kargo", style: TextStyle(color: Colors.grey, fontSize: 13)),
                        Text("2 - 3 İş Günü İçi", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Butonlar
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  ),
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const OrdersListView()),
                          (route) => route.isFirst,
                    );
                  },
                  child: const Text("Siparişlerimi Takip Et", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey[300]!),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const HomeView()),
                        (route) => false,
                  );
                },
                child: const Text("Alışverişe Devam Et", style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}