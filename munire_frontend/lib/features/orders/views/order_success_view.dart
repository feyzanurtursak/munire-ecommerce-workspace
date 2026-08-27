import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../products/views/home_view.dart';
import 'order_list_view.dart';
import '../../../core/theme/theme_provider.dart';

class OrderSuccessView extends StatelessWidget {
  final int orderId;
  final double totalAmount;
  final String paymentMethod;
  final String bankName;
  final String accountHolder;
  final String iban;

  const OrderSuccessView({
    Key? key,
    required this.orderId,
    required this.totalAmount,
    this.paymentMethod = 'credit_card',
    this.bankName = 'Ziraat Bankası',
    this.accountHolder = 'Münire Hatun Doğal Yaşam',
    this.iban = 'TR66 0001 0000 0000 0000 0000 01',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(color: Color(0xFFE8F0E5), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF839577), size: 65),
              ),
              const SizedBox(height: 20),
              Text(
                "Siparişiniz Alındı! 🎉",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.text(context), fontFamily: 'Serif'),
              ),
              const SizedBox(height: 6),
              Text(
                "Doğal ürünleriniz özenle hazırlanmak üzere işleme alındı.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.subtext(context)),
              ),
              const SizedBox(height: 24),

              // ÖZET KART
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Sipariş Kodu", style: TextStyle(color: AppColors.subtext(context), fontSize: 13)),
                        Text("#MNR-$orderId", style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text(context))),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Ödeme Tutarı", style: TextStyle(color: AppColors.subtext(context), fontSize: 13)),
                        Text("₺${totalAmount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF839577), fontSize: 16)),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Ödeme Yöntemi", style: TextStyle(color: AppColors.subtext(context), fontSize: 13)),
                        Text(
                          paymentMethod == 'bank_transfer'
                              ? "Havale / EFT 🏦"
                              : paymentMethod == 'cash_on_delivery'
                              ? "Kapıda Ödeme 🚚"
                              : "Kredi Kartı 💳",
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text(context)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // HAVALE/EFT BİLGİLENDİRME KUTUSU (Eğer Havale seçildiyse)
              if (paymentMethod == 'bank_transfer') ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF839577).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF839577).withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("🏦 Havale / EFT Bilgileri:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context))),
                      const SizedBox(height: 4),
                      Text("Banka: $bankName | Alıcı: $accountHolder", style: TextStyle(fontSize: 12, color: AppColors.text(context))),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: Text(iban, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF839577)))),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: iban));
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("IBAN kopyalandı! 📋")));
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Icon(Icons.copy, size: 16, color: Color(0xFF839577)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const HomeView()),
                          (route) => false,
                    );
                  },
                  child: const Text("Alışverişe Devam Et", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const OrdersListView()),
                  );
                },
                child: Text("Siparişlerimi Görüntüle", style: TextStyle(color: AppColors.subtext(context), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
