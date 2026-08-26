import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../services/admin_coupon_service.dart';
import '../../products/services/product_service.dart';
import '../../products/models/product_model.dart';
import '../../../core/constants/api_constants.dart';

class AdminPanelView extends StatefulWidget {
  const AdminPanelView({Key? key}) : super(key: key);

  @override
  State<AdminPanelView> createState() => _AdminPanelViewState();
}

class _AdminPanelViewState extends State<AdminPanelView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFF839577),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text("Yönetim Paneli", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.confirmation_number_outlined), text: "Kuponlar"),
            Tab(icon: Icon(Icons.price_change_outlined), text: "Fiyat İndirimi"),
            Tab(icon: Icon(Icons.inventory_2_outlined), text: "Ürün & Stok"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _CouponManagementTab(),
          _PriceDiscountTab(),
          _ProductManagementTab(),
        ],
      ),
    );
  }
}

// ==========================================
// TAB 1: GELİŞMİŞ KUPON YÖNETİMİ & HEDEF KİTLE TANIMLAMA
// ==========================================
class _CouponManagementTab extends StatefulWidget {
  const _CouponManagementTab();
  @override
  State<_CouponManagementTab> createState() => _CouponManagementTabState();
}

class _CouponManagementTabState extends State<_CouponManagementTab> {
  final AdminCouponService _couponService = AdminCouponService();
  final DioClient _dioClient = DioClient();

  List<CouponModel> _coupons = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCoupons();
  }

  Future<void> _fetchCoupons() async {
    setState(() => _isLoading = true);
    try {
      _coupons = await _couponService.getAllCoupons();
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  // --- HEDEF KİTLEYE GÖRE KUPON OLUŞTURMA DİYALOĞU ---
  void _showCreateCouponDialog() async {
    final codeController = TextEditingController();
    final discountController = TextEditingController();
    final minOrderController = TextEditingController();
    String discountType = "percent"; // 'percent' veya 'fixed'
    int? validDays = 30; // Varsayılan 30 gün geçerli
    String targetType = "all";
    List<int> selectedUserIds = [];
    List<dynamic> targetableUsers = [];

    try {
      final userRes = await _dioClient.get('/coupons/targetable-users');
      if (userRes.statusCode == 200) {
        targetableUsers = userRes.data;
      }
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Row(
              children: [
                Icon(Icons.confirmation_number_outlined, color: Color(0xFF839577)),
                SizedBox(width: 8),
                Text("Yeni Kupon Tanımla", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: "Kupon Kodu",
                        hintText: "Örn: BAHAR100",
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // İndirim Türü Seçimi (% veya TL)
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text("Yüzdelik (%)")),
                            selected: discountType == "percent",
                            selectedColor: const Color(0xFF839577),
                            labelStyle: TextStyle(color: discountType == "percent" ? Colors.white : Colors.black),
                            onSelected: (_) => setDialogState(() => discountType = "percent"),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text("Sabit Tutar (TL)")),
                            selected: discountType == "fixed",
                            selectedColor: const Color(0xFF839577),
                            labelStyle: TextStyle(color: discountType == "fixed" ? Colors.white : Colors.black),
                            onSelected: (_) => setDialogState(() => discountType = "fixed"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: discountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: discountType == "percent" ? "İndirim Yüzdesi (%)" : "İndirim Tutarı (TL)",
                        hintText: discountType == "percent" ? "Örn: 20" : "Örn: 100",
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: minOrderController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Minimum Sepet Tutarı / Alt Limit (TL)",
                        hintText: "Örn: 1000 (Yoksa 0 bırakın)",
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Geçerlilik Süresi
                    DropdownButtonFormField<int?>(
                      value: validDays,
                      decoration: InputDecoration(
                        labelText: "Kupon Geçerlilik Süresi",
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                      items: const [
                        DropdownMenuItem(value: 3, child: Text("3 Gün")),
                        DropdownMenuItem(value: 7, child: Text("7 Gün (1 Hafta)")),
                        DropdownMenuItem(value: 15, child: Text("15 Gün")),
                        DropdownMenuItem(value: 30, child: Text("30 Gün (1 Ay)")),
                        DropdownMenuItem(value: null, child: Text("Süresiz")),
                      ],
                      onChanged: (val) => setDialogState(() => validDays = val),
                    ),
                    const SizedBox(height: 12),

                    // Hedef Kitle
                    DropdownButtonFormField<String>(
                      value: targetType,
                      decoration: InputDecoration(
                        labelText: "Hedef Kitle",
                        filled: true,
                        fillColor: const Color(0xFFF4F1EA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                      items: const [
                        DropdownMenuItem(value: "all", child: Text("🌐 Tüm Kullanıcılar")),
                        DropdownMenuItem(value: "no_orders", child: Text("🛍️ Hiç Siparişi Olmayanlar")),
                        DropdownMenuItem(value: "frequent_buyers", child: Text("⭐ Sadık Müşteriler (1+ Sipariş)")),
                        DropdownMenuItem(value: "specific_users", child: Text("👥 Seçilen Kullanıcılar")),
                      ],
                      onChanged: (val) => setDialogState(() => targetType = val ?? "all"),
                    ),

                    if (targetType == "specific_users") ...[
                      const SizedBox(height: 10),
                      Container(
                        height: 150,
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(12)),
                        child: ListView.builder(
                          itemCount: targetableUsers.length,
                          itemBuilder: (context, index) {
                            final u = targetableUsers[index];
                            final int uId = u['id'];
                            return CheckboxListTile(
                              dense: true,
                              title: Text("${u['name']} (${u['email']})", style: const TextStyle(fontSize: 12)),
                              value: selectedUserIds.contains(uId),
                              activeColor: const Color(0xFF839577),
                              onChanged: (chk) {
                                setDialogState(() {
                                  if (chk == true) selectedUserIds.add(uId);
                                  else selectedUserIds.remove(uId);
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577)),
                onPressed: () async {
                  final code = codeController.text.trim();
                  final val = double.tryParse(discountController.text.trim()) ?? 0.0;
                  final minOrder = double.tryParse(minOrderController.text.trim()) ?? 0.0;

                  if (code.isEmpty || val <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Geçerli bir kod ve indirim miktarı girin!")));
                    return;
                  }

                  try {
                    final res = await _dioClient.dio.post('/coupons/create-targeted', data: {
                      'code': code,
                      'discount_type': discountType,
                      'discount_value': val,
                      'min_order_amount': minOrder,
                      'valid_days': validDays,
                      'target_type': targetType,
                      'user_ids': selectedUserIds,
                      'min_order_count': 1,
                    });

                    if (!mounted) return;
                    Navigator.pop(ctx);
                    _fetchCoupons();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.data['detail'] ?? "Kupon tanımlandı!"), backgroundColor: const Color(0xFF839577)));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
                  }
                },
                child: const Text("Tanımla ve Yayınla", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF839577),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: _showCreateCouponDialog,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Yeni Kupon Tanımla", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        Expanded(
          child: _coupons.isEmpty
              ? const Center(child: Text("Henüz kupon tanımlanmamış", style: TextStyle(color: Colors.grey)))
              : RefreshIndicator(
            onRefresh: _fetchCoupons,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _coupons.length,
              itemBuilder: (context, index) {
                final coupon = _coupons[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: coupon.active ? const Color(0xFFE8F5E9) : Colors.grey[100],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.confirmation_number,
                          color: coupon.active ? const Color(0xFF839577) : Colors.grey,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              coupon.code,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF36312E), letterSpacing: 1),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.amber[50], borderRadius: BorderRadius.circular(8)),
                                  child: Text("%${coupon.discountPercent} indirim", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber[800])),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: coupon.active ? const Color(0xFFE8F5E9) : Colors.red[50],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    coupon.active ? "Aktif" : "Pasif",
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: coupon.active ? Colors.green : Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: coupon.active,
                        activeColor: const Color(0xFF839577),
                        onChanged: (_) async {
                          try {
                            await _couponService.toggleCoupon(coupon.id);
                            _fetchCoupons();
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red));
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text("Kuponu Sil"),
                              content: Text("\"${coupon.code}\" kuponu silinecek. Emin misiniz?"),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("İptal")),
                                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Sil", style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            try {
                              await _couponService.deleteCoupon(coupon.id);
                              _fetchCoupons();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kupon silindi"), backgroundColor: Colors.orange));
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red));
                            }
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}


// ==========================================
// TAB 2: FİYAT İNDİRİMİ (AYNI KALIYOR)
// ==========================================
class _PriceDiscountTab extends StatefulWidget {
  const _PriceDiscountTab();
  @override
  State<_PriceDiscountTab> createState() => _PriceDiscountTabState();
}

class _PriceDiscountTabState extends State<_PriceDiscountTab> {
  final ProductService _productService = ProductService();
  final AdminCouponService _adminService = AdminCouponService();
  List<ProductModel> _products = [];
  bool _isLoading = true;

  @override
  void initState() { super.initState(); _fetchProducts(); }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try { _products = await _productService.getProducts(); } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  void _showPriceEditDialog(ProductModel product) {
    final priceController = TextEditingController(text: product.price.toStringAsFixed(2));
    final oldPriceController = TextEditingController(text: product.oldPrice?.toStringAsFixed(2) ?? '');
    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(children: [const Icon(Icons.price_change, color: Color(0xFF839577)), const SizedBox(width: 8), Expanded(child: Text(product.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis))]),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: priceController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: "Yeni Fiyat (₺)", filled: true, fillColor: const Color(0xFFF4F1EA), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), prefixIcon: const Icon(Icons.attach_money, color: Color(0xFF839577)))),
        const SizedBox(height: 12),
        TextField(controller: oldPriceController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: "Eski Fiyat / Üstü Çizili (₺)", hintText: "Boş bırakılırsa indirim etiketi kaldırılır", filled: true, fillColor: const Color(0xFFF4F1EA), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), prefixIcon: const Icon(Icons.money_off, color: Colors.orange))),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(12)), child: const Row(children: [Icon(Icons.info_outline, size: 16, color: Colors.blue), SizedBox(width: 8), Expanded(child: Text("\"Eski Fiyat\"ı doldurursanız ürün indirimli görünür.", style: TextStyle(fontSize: 11, color: Colors.blue)))])),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal", style: TextStyle(color: Colors.grey))),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
          onPressed: () async {
            final newPrice = double.tryParse(priceController.text.trim());
            final oldPrice = oldPriceController.text.trim().isEmpty ? null : double.tryParse(oldPriceController.text.trim());
            if (newPrice == null || newPrice <= 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Geçerli bir fiyat girin"), backgroundColor: Colors.red)); return; }
            try { await _adminService.updateProductPrice(product.id, price: newPrice, oldPrice: oldPrice); if (!mounted) return; Navigator.pop(ctx); _fetchProducts(); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${product.name} fiyatı güncellendi! ✅"), backgroundColor: const Color(0xFF839577))); } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red)); }
          },
          child: const Text("Kaydet", style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
    return RefreshIndicator(onRefresh: _fetchProducts, child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: _products.length, itemBuilder: (context, index) {
      final product = _products[index];
      final hasDiscount = product.oldPrice != null && product.oldPrice! > product.price;
      return Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: Container(width: 55, height: 55, color: const Color(0xFFF4F1EA), child: product.images.isNotEmpty ? Image.network('${ApiConstants.baseUrl}${product.images[0]}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.spa, color: Color(0xFF839577))) : const Icon(Icons.spa, color: Color(0xFF839577)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF36312E)), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(children: [
              Text("₺${product.price.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF839577))),
              if (hasDiscount) ...[const SizedBox(width: 8), Text("₺${product.oldPrice!.toStringAsFixed(2)}", style: const TextStyle(fontSize: 12, color: Colors.grey, decoration: TextDecoration.lineThrough)), const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(8)), child: Text("%${(((product.oldPrice! - product.price) / product.oldPrice!) * 100).round()} indirim", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red[700])))],
            ]),
            Text("Stok: ${product.stock}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ])),
          IconButton(onPressed: () => _showPriceEditDialog(product), icon: const Icon(Icons.edit_outlined, color: Color(0xFF839577))),
        ]),
      );
    }));
  }
}

// ==========================================
// TAB 3: ÜRÜN & STOK YÖNETİMİ (YENİ)
// ==========================================
class _ProductManagementTab extends StatefulWidget {
  const _ProductManagementTab();
  @override
  State<_ProductManagementTab> createState() => _ProductManagementTabState();
}

class _ProductManagementTabState extends State<_ProductManagementTab> {
  final ProductService _productService = ProductService();
  final AdminCouponService _adminService = AdminCouponService();
  List<ProductModel> _products = [];
  bool _isLoading = true;

  @override
  void initState() { super.initState(); _fetchProducts(); }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try { _products = await _productService.getProducts(); } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  // YENİ ÜRÜN EKLEME
  void _showCreateProductDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: '1');

    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Row(children: [Icon(Icons.add_box_outlined, color: Color(0xFF839577)), SizedBox(width: 8), Text("Yeni Ürün Ekle", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        _dialogField(nameCtrl, "Ürün Adı", Icons.label_outline),
        const SizedBox(height: 10),
        _dialogField(descCtrl, "Açıklama", Icons.description_outlined, maxLines: 2),
        const SizedBox(height: 10),
        _dialogField(priceCtrl, "Fiyat (₺)", Icons.attach_money, isNumber: true),
        const SizedBox(height: 10),
        _dialogField(stockCtrl, "Stok Adedi", Icons.inventory, isNumber: true),
        const SizedBox(height: 10),
        _dialogField(categoryCtrl, "Kategori ID", Icons.category_outlined, isNumber: true),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal", style: TextStyle(color: Colors.grey))),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
          onPressed: () async {
            if (nameCtrl.text.trim().isEmpty || priceCtrl.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ürün adı ve fiyat zorunludur"), backgroundColor: Colors.red)); return;
            }
            try {
              await _adminService.createProduct({
                'name': nameCtrl.text.trim(),
                'desc': descCtrl.text.trim(),
                'price': double.tryParse(priceCtrl.text.trim()) ?? 0,
                'stock': int.tryParse(stockCtrl.text.trim()) ?? 0,
                'category_id': int.tryParse(categoryCtrl.text.trim()) ?? 1,
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _fetchProducts();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("\"${nameCtrl.text.trim()}\" ürünü eklendi! 🎉"), backgroundColor: const Color(0xFF839577)));
            } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red)); }
          },
          child: const Text("Ekle", style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  // ÜRÜN DÜZENLEME
  void _showEditProductDialog(ProductModel product) {
    final nameCtrl = TextEditingController(text: product.name);
    final descCtrl = TextEditingController(text: product.description);
    final priceCtrl = TextEditingController(text: product.price.toStringAsFixed(2));
    final stockCtrl = TextEditingController(text: product.stock.toString());

    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(children: [const Icon(Icons.edit, color: Color(0xFF839577)), const SizedBox(width: 8), Expanded(child: Text(product.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis))]),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        _dialogField(nameCtrl, "Ürün Adı", Icons.label_outline),
        const SizedBox(height: 10),
        _dialogField(descCtrl, "Açıklama", Icons.description_outlined, maxLines: 2),
        const SizedBox(height: 10),
        _dialogField(priceCtrl, "Fiyat (₺)", Icons.attach_money, isNumber: true),
        const SizedBox(height: 10),
        _dialogField(stockCtrl, "Stok Adedi", Icons.inventory, isNumber: true),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal", style: TextStyle(color: Colors.grey))),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
          onPressed: () async {
            try {
              await _adminService.updateProduct(product.id, {
                'name': nameCtrl.text.trim(),
                'desc': descCtrl.text.trim(),
                'price': double.tryParse(priceCtrl.text.trim()),
                'stock': int.tryParse(stockCtrl.text.trim()),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _fetchProducts();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ürün güncellendi! ✅"), backgroundColor: Color(0xFF839577)));
            } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red)); }
          },
          child: const Text("Kaydet", style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  // ÜRÜN SİLME
  void _deleteProduct(ProductModel product) async {
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text("Ürünü Sil"),
      content: Text("\"${product.name}\" ürünü kalıcı olarak silinecek. Emin misiniz?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("İptal")),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Sil", style: TextStyle(color: Colors.red))),
      ],
    ));
    if (confirm == true) {
      try {
        await _adminService.deleteProduct(product.id);
        _fetchProducts();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("\"${product.name}\" silindi"), backgroundColor: Colors.orange));
      } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red)); }
    }
  }

  Widget _dialogField(TextEditingController ctrl, String label, IconData icon, {bool isNumber = false, int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label, filled: true, fillColor: const Color(0xFFF4F1EA),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        prefixIcon: Icon(icon, color: const Color(0xFF839577)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
    return Column(children: [
      // Yeni Ürün Ekle Butonu
      Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, height: 48, child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
        onPressed: _showCreateProductDialog,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Yeni Ürün Ekle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ))),

      // Ürün Listesi
      Expanded(child: RefreshIndicator(onRefresh: _fetchProducts, child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          final bool lowStock = product.stock <= 5;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: lowStock ? Border.all(color: Colors.red.withOpacity(0.4), width: 1.5) : null,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
            ),
            child: Row(children: [
              // Görsel
              ClipRRect(borderRadius: BorderRadius.circular(14), child: Container(
                width: 55, height: 55, color: const Color(0xFFF4F1EA),
                child: product.images.isNotEmpty
                    ? Image.network('${ApiConstants.baseUrl}${product.images[0]}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.spa, color: Color(0xFF839577)))
                    : const Icon(Icons.spa, color: Color(0xFF839577)),
              )),
              const SizedBox(width: 12),

              // Bilgiler
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF36312E)), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text("₺${product.price.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF839577))),
                const SizedBox(height: 2),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: lowStock ? Colors.red[50] : Colors.green[50], borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      lowStock ? "⚠️ Stok: ${product.stock}" : "Stok: ${product.stock}",
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: lowStock ? Colors.red : Colors.green[800]),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text("ID: ${product.id}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ]),
              ])),

              // Düzenle & Sil
              Column(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  onPressed: () => _showEditProductDialog(product),
                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF839577), size: 20),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
                IconButton(
                  onPressed: () => _deleteProduct(product),
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ]),
            ]),
          );
        },
      ))),
    ]);
  }
}