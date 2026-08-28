import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  Future<void> _callShippingCompany(String? company) async {
    final name = (company ?? '').toLowerCase();
    String phone = "4440606";
    if (name.contains("yurtiçi") || name.contains("yurtici")) phone = "4449999";
    else if (name.contains("aras")) phone = "4442552";
    else if (name.contains("ptt")) phone = "4441788";
    else if (name.contains("sürat") || name.contains("surat")) phone = "08502020202";
    else if (name.contains("hepsijet")) phone = "08505580333";
    else if (name.contains("trendyol")) phone = "08507559999";

    final Uri phoneUri = Uri.parse("tel:$phone");
    try {
      await launchUrl(phoneUri);
    } catch (_) {}
  }

  void _showReturnDialog(Order order) {
    String selectedReason = "Vazgeçtim / İhtiyacım Kalmadı";
    final noteController = TextEditingController();
    final List<String> reasons = [
      "Vazgeçtim / İhtiyacım Kalmadı",
      "Ürün Hasarlı / Kırık Geldi",
      "Beklediğim Gibi Değil / Kalitesiz",
      "Yanlış Ürün Gönderildi",
      "Diğer (Açıklama Yazınız)",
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
              content: SingleChildScrollView(
                child: Column(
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
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: "İade Açıklama Notunuz (İsteğe Bağlı)",
                        hintText: "İade sebebinizi detaylı olarak yazabilirsiniz...",
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Vazgeç", style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF839577),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () async {
                    final String newReturnCode = "TR-MNR-${100000 + Random().nextInt(900000)}";
                    final String fullReason = selectedReason == "Diğer (Açıklama Yazınız)" && noteController.text.trim().isNotEmpty
                        ? "Diğer: ${noteController.text.trim()}"
                        : selectedReason;

                    try {
                      await _orderService.requestReturn(order.id, fullReason, newReturnCode);
                      await _storage.write(key: 'return_code_${widget.orderId}', value: newReturnCode);
                      await _storage.write(key: 'return_reason_${widget.orderId}', value: fullReason);

                      setState(() {
                        _returnCode = newReturnCode;
                        _returnReason = fullReason;
                        _isReturnRequested = true;
                        _orderFuture = _orderService.getOrderDetail(widget.orderId);
                      });

                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('İade talebiniz iletildi. İade Kodu: $newReturnCode 📦'), backgroundColor: const Color(0xFF839577)),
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
              // 1. SİPARİŞ DURUM KARTI (CANLI STEPPER)
              _buildStatusCard(statusInfo, order),
              const SizedBox(height: 16),

              // 2. SİPARİŞ İPTAL EDİLSE DE ASLA SİLİNMEYEN KARGO KARTI
              _buildShippingInfoCard(order, isCancelled),
              const SizedBox(height: 16),

              // 3. İADE KODU KARTI (EĞER İADE TALEBİ VARSA)
              if (_isReturnRequested || order.status.toLowerCase() == 'iade_talebi') ...[
                _buildReturnCodeCard(),
                const SizedBox(height: 16),
              ],

              // 4. İADE ET BUTONU (EĞER TESLİM EDİLDİYSE VE İADE EDİLMEMİŞSE)
              if (isDelivered && !_isReturnRequested && order.status.toLowerCase() != 'iade_talebi') ...[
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

  // CANLI KARGO TAKİP STEPPER'I
  Widget _buildStatusCard(OrderStatusInfo statusInfo, Order order) {
    final String status = order.status.toLowerCase();

    final List<Map<String, dynamic>> steps = [
      {'key': 'pending', 'label': 'Beklemede', 'icon': Icons.hourglass_empty, 'color': const Color(0xFFB8860B)},
      {'key': 'preparing', 'label': 'Hazırlanıyor', 'icon': Icons.inventory_2_outlined, 'color': const Color(0xFF3E6BB0)},
      {'key': 'shipped', 'label': 'Kargoda', 'icon': Icons.local_shipping, 'color': const Color(0xFFE67E22)},
      {'key': 'completed', 'label': 'Teslim Edildi', 'icon': Icons.check_circle, 'color': const Color(0xFF2C7A3D)},
    ];

    int currentStep = 0;
    final Map<String, int> statusMap = {
      'pending': 0,
      'preparing': 1, 'hazirlaniyor': 1,
      'shipped': 2, 'kargoda': 2,
      'completed': 3, 'delivered': 3, 'teslim edildi': 3,
    };
    currentStep = statusMap[status] ?? 0;

    final bool isCancelled = status == 'cancelled' || status == 'iptal';
    final bool isReturn = status == 'iade_talebi';

    if (isCancelled) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFFDE8E8), borderRadius: BorderRadius.circular(20)),
        child: const Row(
          children: [
            Icon(Icons.cancel, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Sipariş İptal Edildi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
                  SizedBox(height: 2),
                  Text("Bu sipariş iptal edilmiştir.", style: TextStyle(fontSize: 12, color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (isReturn) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFF2E7DF), borderRadius: BorderRadius.circular(20)),
        child: const Row(
          children: [
            Icon(Icons.assignment_return, color: Color(0xFFB87864), size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("İade Talebi Oluşturuldu", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFB87864))),
                  SizedBox(height: 2),
                  Text("İade talebiniz inceleniyor. Aşağıdaki iade kargo koduyla ürünü teslim edebilirsiniz.", style: TextStyle(fontSize: 12, color: Color(0xFFB87864))),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Sipariş Takip", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF36312E))),
          const SizedBox(height: 20),
          Row(
            children: List.generate(steps.length, (index) {
              final step = steps[index];
              final bool isActive = index <= currentStep;
              final Color stepColor = isActive ? (step['color'] as Color) : Colors.grey[300]!;

              return Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (index > 0)
                          Expanded(
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: index <= currentStep ? (steps[index - 1]['color'] as Color) : Colors.grey[200],
                              ),
                            ),
                          ),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: stepColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(step['icon'] as IconData, size: 16, color: Colors.white),
                        ),
                        if (index < steps.length - 1)
                          Expanded(
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: index < currentStep ? stepColor : Colors.grey[200],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step['label'] as String,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: index == currentStep ? FontWeight.bold : FontWeight.normal,
                        color: index == currentStep ? const Color(0xFF36312E) : Colors.grey,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // KARGO TAKİP KARTI
  Widget _buildShippingInfoCard(Order order, bool isCancelled) {
    final hasCompany = order.shippingCompany != null && order.shippingCompany!.isNotEmpty;
    final hasTracking = order.trackingNumber != null && order.trackingNumber!.isNotEmpty;
    final company = hasCompany ? order.shippingCompany! : 'MNG / Aras Kargo';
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

  // İADE KARGO KODU KARTI (TRENDYOL STİLİ)
  Widget _buildReturnCodeCard() {
    final code = _returnCode ?? 'TR-MNR-849201';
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
          Row(
            children: [
              const Icon(Icons.assignment_return, color: Color(0xFFB87864), size: 20),
              const SizedBox(width: 8),
              const Text("İade Kargo Kodunuz", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFB87864))),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.copy, size: 16, color: Color(0xFFB87864)),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("İade Kargo Kodu kopyalandı! 📋")));
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Text(
              code,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2, color: Color(0xFFB87864)),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "📦 İade Adımları:\n1. Ürünü faturasıyla paketleyin.\n2. Anlaşmalı kargo şubesine yukarıdaki iade kodunu iletin (Kargo Ücretsizdir).\n3. Ürün satıcıya ulaşıp onaylandığında ücret iadeniz hesabınıza aktarılacaktır.",
            style: TextStyle(fontSize: 11, color: Colors.grey[700], height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile(OrderItem item) {
    final imgUrl = _resolveImageUrl(item.product?.imageUrl);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 50,
              height: 50,
              color: const Color(0xFFF4F1EA),
              child: imgUrl != null ? Image.network(imgUrl, fit: BoxFit.cover) : const Icon(Icons.spa, color: Color(0xFF839577)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product?.name ?? 'Ürün', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF36312E))),
                const SizedBox(height: 2),
                Text("Adet: ${item.quantity}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Text("₺${(item.price * item.quantity).toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF839577))),
        ],
      ),
    );
  }

  Widget _buildAddressCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Teslimat Adresi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36312E))),
          const Divider(height: 16),
          Text(order.shippingAddress, style: const TextStyle(fontSize: 13, color: Colors.grey, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildTotalCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Toplam Tutar:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF36312E))),
          Text("₺${order.totalAmount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF839577))),
        ],
      ),
    );
  }
}
