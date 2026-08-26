import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/network/dio_client.dart';

class MyCouponsView extends StatefulWidget {
  const MyCouponsView({Key? key}) : super(key: key);

  @override
  State<MyCouponsView> createState() => _MyCouponsViewState();
}

class _MyCouponsViewState extends State<MyCouponsView> {
  final DioClient _dioClient = DioClient();
  List<dynamic> _coupons = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchMyCoupons();
  }

  Future<void> _fetchMyCoupons() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await _dioClient.get('/coupons/my-coupons');
      if (res.statusCode == 200) {
        setState(() {
          _coupons = res.data;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Kuponlar yüklenemedi. Lütfen giriş yaptığınızdan emin olun.";
      });
    }
  }

  // Dış paket (intl) gerektirmeyen saf Dart tarih formatlayıcı
  String _formatDate(String? dateStr) {
    if (dateStr == null) return "Süresiz";
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();
      return "$day.$month.$year";
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        title: const Text(
          "İndirim Kuponlarım",
          style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _coupons.isEmpty
          ? const Center(
        child: Text(
          "Tanımlı indirim kuponunuz bulunmuyor 🌿",
          style: TextStyle(color: Colors.grey, fontSize: 15),
        ),
      )
          : RefreshIndicator(
        onRefresh: _fetchMyCoupons,
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: _coupons.length,
          itemBuilder: (context, index) {
            final coupon = _coupons[index];
            final bool isFixed = coupon['discount_type'] == 'fixed';
            final double val = (coupon['discount_value'] ?? coupon['discount_percent'] ?? 0).toDouble();
            final double minOrder = (coupon['min_order_amount'] ?? 0).toDouble();
            final String? validUntil = coupon['valid_until'];

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Sol İndirim Rozeti
                  Container(
                    width: 105,
                    padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF839577),
                      borderRadius: BorderRadius.horizontal(left: Radius.circular(20)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isFixed ? "${val.toStringAsFixed(0)} TL" : "%${val.toStringAsFixed(0)}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "İNDİRİM",
                          style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1),
                        ),
                      ],
                    ),
                  ),
                  // Sağ Bilgi ve Kupon Kodu
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                coupon['code'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  letterSpacing: 1.5,
                                  color: Color(0xFF36312E),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.copy, size: 18, color: Color(0xFF839577)),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: coupon['code']));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text("${coupon['code']} panoya kopyalandı!"),
                                      backgroundColor: const Color(0xFF839577),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                              )
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (minOrder > 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  const Icon(Icons.shopping_bag_outlined, size: 13, color: Colors.orange),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Alt Limit: ${minOrder.toStringAsFixed(0)} TL",
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Row(
                            children: [
                              Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                "Son Kullanım: ${_formatDate(validUntil)}",
                                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
