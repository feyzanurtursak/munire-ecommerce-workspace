import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:munire_frontend/core/constants/api_constants.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/order_model.dart';
import '../services/order_service.dart' hide Order;

class OrderDetailView extends StatefulWidget {
  final int orderId;
  const OrderDetailView({super.key, required this.orderId});

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> {
  final OrderService _orderService = OrderService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late Future<Order> _orderFuture;

  String? _returnCode;
  String? _returnReason;
  bool _isReturnRequested = false;

  @override
  void initState() {
    super.initState();
    _orderFuture = _orderService.getOrderDetail(widget.orderId);
    _checkReturnStatus();
  }

  // İade Kodu Bilgisini Hafızadan Kontrol Et
  Future<void> _checkReturnStatus() async {
    try {
      String? savedCode = await _storage.read(key: 'return_code_${widget.orderId}');
      String? savedReason = await _storage.read(key: 'return_reason_${widget.orderId}');
      if (savedCode != null) {
        setState(() {
          _returnCode = savedCode;
          _returnReason = savedReason;
          _isReturnRequested = true;
        });
      }
    } catch (_) {}
  }

  // Trendyol Tarzı İade Talebi Oluşturma & İade Kargo Kodu Üretme
  void _showReturnDialog(Order order) {
    String selectedReason = "Vazgeçtim / İhtiyacım Kalmadı";
    final List<String> reasons = [
      "Vazgeçtim / İhtiyacım Kalmadı",
      "Ürün Hasarlı / Kırık Geldi",
      "Beklediğim Gibi Değil / Kalitesiz",
      "Yanlış Ürün Gönderildi",
    ];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Row(
                children: [
                  Icon(Icons.assignment_return_outlined, color: Color(0xFF839577)),
                  SizedBox(width: 8),
                  Text("Kolay İade Talebi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Sipariş #${order.id} için iade nedeninizi seçiniz:", style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedReason,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF4F1EA),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    items: reasons.map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedReason = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Vazgeç", style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () async {
                    final String newReturnCode = "MNR-IADE-${100000 + Random().nextInt(900000)}";

                    try {
                      // 1. Backend Veritabanını Güncelle
                      await _orderService.requestReturn(order.id, selectedReason, newReturnCode);

                      // 2. Yerel Hafızayı Güncelle
                      await _storage.write(key: 'return_code_${widget.orderId}', value: newReturnCode);
                      await _storage.write(key: 'return_reason_${widget.orderId}', value: selectedReason);

                      setState(() {
                        _returnCode = newReturnCode;
                        _returnReason = selectedReason;
                        _isReturnRequested = true;
                        _orderFuture = _orderService.getOrderDetail(widget.orderId); // Yenile
                      });

                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('İade talebiniz veritabanına iletildi. İade Kodu: $newReturnCode'), backgroundColor: const Color(0xFF839577)),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('İade iletilemedi: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  child: const Text("İade Kodu Oluştur ve İlet", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Kargo Şirketini Arama
  Future<void> _callShippingCompany(String? company) async {
    final Uri phoneUri = Uri.parse("tel:4440606"); // Örnek Kargo Çağrı Merkezi
    try {
      await launchUrl(phoneUri);
    } catch (_) {}
  }

  String? _resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    final base = ApiConstants.baseUrl.replaceAll(RegExp(r'/api/?$'), '');
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)), onPressed: () => Navigator.pop(context)),
        title: Text('Sipariş #${widget.orderId}', style: const TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: FutureBuilder<Order>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(child: Text('Sipariş yüklenemedi.\n${snapshot.error ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)));
          }

          final order = snapshot.data!;
          final statusInfo = OrderStatusInfo.fromStatus(order.status);
          final bool isDelivered = order.status.toLowerCase() == 'completed' || order.status.toLowerCase() == 'delivered' || order.status.toLowerCase() == 'teslim edildi';
          final bool isCancelled = order.status.toLowerCase() == 'cancelled' || order.status.toLowerCase() == 'iptal';

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // 1. SİPARİŞ DURUM KARTI
              _buildStatusCard(statusInfo, order),
              const SizedBox(height: 16),

              // 2. SİPARİŞ İPTAL EDİLSE VEYA SORUN OLSADA ASLA SİLİNMEYEN KARGO KARTI
              _buildShippingInfoCard(order, isCancelled),
              const SizedBox(height: 16),

              // 3. İADE KODU KARTI (EĞER İADE TALEBİ VARSA)
              if (_isReturnRequested) ...[
                _buildReturnCodeCard(),
                const SizedBox(height: 16),
              ],

              // 4. İADE ET BUTONU (EĞER TESLİM EDİLDİYSE VE İADE EDİLMEMİŞSE)
              if (isDelivered && !_isReturnRequested) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB87864),
                      side: const BorderSide(color: Color(0xFFB87864)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    onPressed: () => _showReturnDialog(order),
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: const Text("Kolay İade Talebi Oluştur", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 5. ÜRÜNLER LİSTESİ
              const Text('Siparişteki Ürünler', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E), fontSize: 16)),
              const SizedBox(height: 10),
              ...order.items.map((item) => _buildItemTile(item)),
              const SizedBox(height: 16),

              // 6. TESLİMAT ADRESİ KARTI
              _buildAddressCard(order),
              const SizedBox(height: 16),

              // 7. ÖDEME ÖZET KARTI
              _buildTotalCard(order),
            ],
          );
        },
      ),
    );
  }

  // SIPARIS DURUM KARTI
  Widget _buildStatusCard(OrderStatusInfo statusInfo, Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Color(statusInfo.colorValue).withOpacity(0.15),
            radius: 22,
            child: Icon(Icons.local_shipping, color: Color(statusInfo.colorValue), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Sipariş Durumu", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                const SizedBox(height: 2),
                Text(statusInfo.label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(statusInfo.colorValue))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // İPTAL EDİLSE BİLE ASLA SİLİNMEYEN KARGO VE BİLGİ KARTI
  Widget _buildShippingInfoCard(Order order, bool isCancelled) {
    final hasTracking = order.trackingNumber != null && order.trackingNumber!.isNotEmpty;
    final company = order.shippingCompany ?? 'Kargo Şirketi';
    final trackingNo = hasTracking ? order.trackingNumber! : 'Henüz Tanımlanmadı';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCancelled ? const Color(0xFFFDE8E8) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.inventory_2_outlined, color: isCancelled ? Colors.red : const Color(0xFF839577), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    isCancelled ? "İptal Edilen Kargo Bilgisi" : "Kargo Takip Bilgileri",
                    style: TextStyle(fontWeight: FontWeight.bold, color: isCancelled ? Colors.red : const Color(0xFF36312E), fontSize: 14),
                  ),
                ],
              ),
              if (hasTracking)
                TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => _callShippingCompany(company),
                  icon: const Icon(Icons.phone, size: 14, color: Color(0xFF839577)),
                  label: const Text("Kargoyu Ara", style: TextStyle(fontSize: 12, color: Color(0xFF839577), fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Kargo Firması:", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              Text(company, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF36312E))),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Takip Numarası:", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              Text(trackingNo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF839577))),
            ],
          ),
        ],
      ),
    );
  }

  // İADE KARGO KODU KARTI
  Widget _buildReturnCodeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2E7DF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB87864)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.assignment_return, color: Color(0xFFB87864), size: 20),
              SizedBox(width: 8),
              Text("İade Talebiniz Alındı", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB87864), fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          Text("Neden: ${_returnReason ?? 'Belirtilmedi'}", style: TextStyle(fontSize: 12, color: Colors.grey[700])),
          const Divider(height: 16),
          const Text("İade Kargo Kodunuz:", style: TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          SelectableText(
            _returnCode ?? '',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFB87864), letterSpacing: 2),
          ),
          const SizedBox(height: 6),
          Text(
            "Bu kodu kargo şubesine vererek paketiniz ücretsiz iade edebilirsiniz.",
            style: TextStyle(fontSize: 11, color: Colors.grey[700], fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile(OrderItem item) {
    final imageUrl = _resolveImageUrl(item.product?.imageUrl);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 5)],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imageUrl != null
                ? Image.network(imageUrl, width: 54, height: 54, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallbackThumb())
                : _fallbackThumb(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(item.product?.name ?? 'Ürün #${item.productId}', style: const TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold, fontSize: 13)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('x${item.quantity}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text('₺${(item.price * item.quantity).toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold)),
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
      color: const Color(0xFFF4F1EA),
      child: const Icon(Icons.spa_outlined, color: Color(0xFF839577)),
    );
  }

  Widget _buildAddressCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Teslimat Adresi', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
          const SizedBox(height: 6),
          Text(order.shippingAddress, style: TextStyle(color: Colors.grey[700], fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildTotalCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF36312E), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Toplam Tutar', style: TextStyle(color: Colors.white70)),
          Text('₺${order.totalAmount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }
}