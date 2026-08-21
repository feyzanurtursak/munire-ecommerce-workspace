import 'package:flutter/material.dart';
import '../services/admin_order_service.dart';
import '../../orders/models/order_model.dart';
import '../../orders/views/order_detail_view.dart';

class AdminOrdersView extends StatefulWidget {
  const AdminOrdersView({Key? key}) : super(key: key);

  @override
  State<AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends State<AdminOrdersView> with SingleTickerProviderStateMixin {
  final AdminOrderService _adminOrderService = AdminOrderService();
  late TabController _tabController;

  List<Order> _allOrders = [];
  bool _isLoading = true;
  String? _errorMessage;

  final List<String> _tabs = [
    'Tümü',
    'Bekleyenler',
    'Hazırlananlar',
    'Kargodakiler',
    'Tamamlananlar',
    'İade Talepleri',
    'İptal Edilenler',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _fetchOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final orders = await _adminOrderService.getAllOrders();
      setState(() {
        _allOrders = orders;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<Order> _filterOrdersByTab(int tabIndex) {
    switch (tabIndex) {
      case 1: // Bekleyenler
        return _allOrders.where((o) => o.status.toLowerCase() == 'pending').toList();
      case 2: // Hazırlananlar
        return _allOrders.where((o) =>
        o.status.toLowerCase() == 'preparing' ||
            o.status.toLowerCase() == 'hazirlaniyor' ||
            o.status.toLowerCase() == 'hazırlanıyor').toList();
      case 3: // Kargodakiler
        return _allOrders.where((o) =>
        o.status.toLowerCase() == 'shipped' ||
            o.status.toLowerCase() == 'kargoda').toList();
      case 4: // Tamamlananlar
        return _allOrders.where((o) =>
        o.status.toLowerCase() == 'completed' ||
            o.status.toLowerCase() == 'delivered' ||
            o.status.toLowerCase() == 'teslim edildi').toList();
      case 5: // İade Talepleri (MNR-IADE veya İade Statüsündekiler)
        return _allOrders.where((o) =>
        o.status.toLowerCase().contains('iade') ||
            o.status.toLowerCase().contains('return') ||
            o.shippingAddress.contains('MNR-IADE')).toList();
      case 6: // İptal Edilenler
        return _allOrders.where((o) =>
        o.status.toLowerCase() == 'cancelled' ||
            o.status.toLowerCase() == 'iptal').toList();
      default: // Tümü
        return _allOrders;
    }
  }

  Future<void> _changeOrderStatus(Order order, String newStatus, {String? trackingNo, String? company}) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sipariş durumu güncelleniyor...'), duration: Duration(seconds: 1)),
      );

      final updatedOrder = await _adminOrderService.updateOrderStatus(
        order.id,
        newStatus,
        trackingNumber: trackingNo,
        shippingCompany: company,
      );

      setState(() {
        final index = _allOrders.indexWhere((o) => o.id == order.id);
        if (index != -1) {
          _allOrders[index] = updatedOrder;
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sipariş #${order.id} durumu güncellendi.'),
            backgroundColor: const Color(0xFF839577),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Güncelleme hatası: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showStatusDialog(Order order) {
    String selectedStatus = order.status;
    final trackingController = TextEditingController(text: order.trackingNumber ?? '');
    final companyController = TextEditingController(text: order.shippingCompany ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text('Sipariş #${order.id} Durumunu Değiştir'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: ['pending', 'preparing', 'shipped', 'completed', 'cancelled', 'iade_talebi'].contains(selectedStatus)
                          ? selectedStatus
                          : 'pending',
                      decoration: InputDecoration(
                        labelText: 'Yeni Sipariş Durumu',
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'pending', child: Text('🟡 Beklemede')),
                        DropdownMenuItem(value: 'preparing', child: Text('🔵 Hazırlanıyor')),
                        DropdownMenuItem(value: 'shipped', child: Text('🚚 Kargoda')),
                        DropdownMenuItem(value: 'completed', child: Text('🟢 Teslim Edildi / Tamamlandı')),
                        DropdownMenuItem(value: 'iade_talebi', child: Text('🔄 İade Talebi')),
                        DropdownMenuItem(value: 'cancelled', child: Text('🔴 İptal / İade Onaylandı')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedStatus = val);
                      },
                    ),
                    if (selectedStatus == 'shipped') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: companyController,
                        decoration: InputDecoration(
                          labelText: 'Kargo Firması (Örn: MNG, Aras)',
                          filled: true,
                          fillColor: const Color(0xFFF4F1EA),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: trackingController,
                        decoration: InputDecoration(
                          labelText: 'Kargo Takip Numarası',
                          filled: true,
                          fillColor: const Color(0xFFF4F1EA),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                  onPressed: () {
                    Navigator.pop(context);
                    _changeOrderStatus(
                      order,
                      selectedStatus,
                      trackingNo: trackingController.text,
                      company: companyController.text,
                    );
                  },
                  child: const Text('Kaydet ve Güncelle', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        title: const Text('🛡️ Admin Sipariş Yönetimi', style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)), onPressed: () => Navigator.pop(context)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: const Color(0xFF839577),
          labelColor: const Color(0xFF839577),
          unselectedLabelColor: Colors.grey,
          tabs: _tabs.map((tab) => Tab(text: tab)).toList(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : _errorMessage != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 15)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _fetchOrders, child: const Text('Tekrar Dene')),
          ],
        ),
      )
          : TabBarView(
        controller: _tabController,
        children: List.generate(_tabs.length, (tabIndex) {
          final orders = _filterOrdersByTab(tabIndex);
          if (orders.isEmpty) {
            return Center(child: Text('Bu kategoride sipariş bulunamadı.', style: TextStyle(color: Colors.grey[600], fontSize: 14)));
          }
          return RefreshIndicator(
            onRefresh: _fetchOrders,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) => _buildOrderAdminCard(orders[index]),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildOrderAdminCard(Order order) {
    final statusInfo = OrderStatusInfo.fromStatus(order.status);
    final bool isReturnTab = order.status.toLowerCase().contains('iade') || order.shippingAddress.contains('MNR-IADE');

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey[200]!)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Sipariş #${order.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF36312E))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Color(statusInfo.colorValue).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(statusInfo.label, style: TextStyle(color: Color(statusInfo.colorValue), fontWeight: FontWeight.bold, fontSize: 11)),
                ),
              ],
            ),
            const Divider(height: 20),

            if (order.userName != null || order.userEmail != null) ...[
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 18, color: Color(0xFF839577)),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${order.userName ?? ''} (${order.userEmail ?? ''})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 6),
            ],

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(child: Text(order.shippingAddress, style: TextStyle(color: Colors.grey[700], fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${order.itemCount} Ürün', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Text('₺${order.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF36312E))),
              ],
            ),
            const SizedBox(height: 14),

            // AKSİYON BUTONLARI
            Row(
              children: [
                // EĞER İADE TALEBİ VARSA: İADEYİ ONAYLA VEYA REDDET
                if (isReturnTab) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), foregroundColor: Colors.white),
                      onPressed: () => _changeOrderStatus(order, 'cancelled'),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('İadeyi Onayla', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                      onPressed: () => _changeOrderStatus(order, 'completed'),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('İadeyi Reddet', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ] else if (order.status.toLowerCase() == 'pending') ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700], foregroundColor: Colors.white),
                      onPressed: () => _changeOrderStatus(order, 'preparing'),
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Hazırlanıyor Yap', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                if (!isReturnTab)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF36312E), side: BorderSide(color: Colors.grey[300]!)),
                      onPressed: () => _showStatusDialog(order),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Durum Değiştir', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => OrderDetailView(orderId: order.id)));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}