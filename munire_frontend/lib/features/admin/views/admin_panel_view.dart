import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../services/admin_coupon_service.dart';
import '../../products/services/product_service.dart';
import '../../products/models/product_model.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/theme/theme_provider.dart';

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
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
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
            Tab(icon: Icon(Icons.inventory_2_outlined), text: "Ürün, Stok & Fırsat"),
            Tab(icon: Icon(Icons.notifications_active_outlined), text: "Bildirim Gönder 📢"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _CouponManagementTab(),
          _PriceDiscountTab(),
          _ProductManagementTab(),
          _SendNotificationTab(),
        ],
      ),
    );
  }
}

// ==========================================
// TAB 1: KUPON YÖNETİMİ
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

  void _showCreateCouponDialog() async {
    final codeController = TextEditingController();
    final discountController = TextEditingController();
    final minOrderController = TextEditingController();
    String discountType = "percent";
    int? validDays = 30;
    String targetType = "all";

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.card(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                const Icon(Icons.confirmation_number_outlined, color: Color(0xFF839577)),
                const SizedBox(width: 8),
                Text("Yeni Kupon Tanımla", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: "Kupon Kodu", hintText: "Örn: BAHAR100", filled: true),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text("% Yüzde"),
                            selected: discountType == "percent",
                            onSelected: (val) => setDialogState(() => discountType = "percent"),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text("₺ Sabit TL"),
                            selected: discountType == "fixed",
                            onSelected: (val) => setDialogState(() => discountType = "fixed"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: discountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: discountType == "percent" ? "İndirim Yüzdesi (%)" : "İndirim Tutarı (₺)",
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: minOrderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Sepet Alt Limiti (₺)", hintText: "0 ise limitsiz", filled: true),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577)),
                onPressed: () async {
                  if (codeController.text.trim().isEmpty || discountController.text.trim().isEmpty) return;
                  try {
                    await _dioClient.dio.post('/coupons/create-targeted', data: {
                      'code': codeController.text.trim(),
                      'discount_type': discountType,
                      'discount_value': double.parse(discountController.text.trim()),
                      'min_order_amount': double.tryParse(minOrderController.text.trim()) ?? 0.0,
                      'valid_days': validDays,
                      'target_type': targetType,
                    });
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    _fetchCoupons();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kupon oluşturuldu! 🌿")));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
                  }
                },
                child: const Text("Oluştur", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
              onPressed: _showCreateCouponDialog,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Yeni Kupon Tanımla", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchCoupons,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _coupons.length,
              itemBuilder: (context, index) {
                final coupon = _coupons[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 8)]),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(coupon.code, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.text(context))),
                          const SizedBox(height: 4),
                          Text(coupon.discountType == "fixed" ? "${coupon.discountValue.toStringAsFixed(0)} ₺ İndirim" : "%${coupon.discountPercent} İndirim", style: const TextStyle(color: Color(0xFF839577), fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Switch(
                        value: coupon.active,
                        activeThumbColor: const Color(0xFF839577),
                        onChanged: (val) async {
                          await _couponService.toggleCoupon(coupon.id);
                          _fetchCoupons();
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
// TAB 2: FİYAT İNDİRİMİ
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
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try {
      _products = await _productService.getProducts();
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  void _showPriceEditDialog(ProductModel product) {
    final priceCtrl = TextEditingController(text: product.price.toStringAsFixed(2));
    final oldPriceCtrl = TextEditingController(text: product.oldPrice?.toStringAsFixed(2) ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text("${product.name} Fiyatı", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "İndirimli / Satış Fiyatı (₺)", filled: true)),
            const SizedBox(height: 10),
            TextField(controller: oldPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Eski / Üstü Çizili Fiyat (₺)", filled: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577)),
            onPressed: () async {
              try {
                await _adminService.updateProductPrice(
                  product.id,
                  price: double.tryParse(priceCtrl.text.trim()),
                  oldPrice: double.tryParse(oldPriceCtrl.text.trim()),
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                _fetchProducts();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Kaydet", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
    return RefreshIndicator(
      onRefresh: _fetchProducts,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 8)]),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 55,
                    height: 55,
                    color: isDark ? const Color(0xFF283029) : const Color(0xFFF4F1EA),
                    child: product.images.isNotEmpty ? Image.network('${ApiConstants.baseUrl}${product.images[0]}', fit: BoxFit.cover) : const Icon(Icons.spa, color: Color(0xFF839577)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context)), maxLines: 1),
                      Text("₺${product.price.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF839577))),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.edit_outlined, color: Color(0xFF839577)), onPressed: () => _showPriceEditDialog(product)),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ==========================================
// TAB 3: ÜRÜN, STOK & FIRSAT YÖNETİMİ
// ==========================================
class _ProductManagementTab extends StatefulWidget {
  const _ProductManagementTab();
  @override
  State<_ProductManagementTab> createState() => _ProductManagementTabState();
}

class _ProductManagementTabState extends State<_ProductManagementTab> {
  final ProductService _productService = ProductService();
  final AdminCouponService _adminService = AdminCouponService();
  final DioClient _dioClient = DioClient();
  List<ProductModel> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try {
      _products = await _productService.getProducts();
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  void _showCreateProductDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.add_box_outlined, color: Color(0xFF839577)),
            const SizedBox(width: 8),
            Text("Yeni Ürün Ekle", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Ürün Adı", filled: true)),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: "Açıklama", filled: true)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Fiyat (₺)", filled: true))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Stok", filled: true))),
                ],
              ),
              const SizedBox(height: 10),
              TextField(controller: categoryCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Kategori ID (1: Doğal Taş, 2: Aromaterapi, 3: Doğal)", filled: true)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577)),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || priceCtrl.text.trim().isEmpty) return;
              try {
                await _adminService.createProduct({
                  'name': nameCtrl.text.trim(),
                  'desc': descCtrl.text.trim(),
                  'price': double.tryParse(priceCtrl.text.trim()) ?? 0.0,
                  'stock': int.tryParse(stockCtrl.text.trim()) ?? 0,
                  'category_id': int.tryParse(categoryCtrl.text.trim()) ?? 1,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _fetchProducts();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("\"${nameCtrl.text.trim()}\" ürünü başarıyla eklendi! 🌿")));
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Ekle", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSetFlashSaleDialog(ProductModel product) {
    final titleCtrl = TextEditingController(text: "GÜNÜN FIRSATI ⏳");
    final priceCtrl = TextEditingController(text: (product.price * 0.8).toStringAsFixed(0));
    int hours = 24;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.card(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                const Icon(Icons.hourglass_top, color: Colors.amber),
                const SizedBox(width: 8),
                Text("Kampanya / Fırsat Belirle ⏳", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: "Fırsat / Kampanya Başlığı", hintText: "Örn: GECEYE ÖZEL %30 İNDİRİM 🌙", filled: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Fırsat Satış Fiyatı (₺)", filled: true),
                  ),
                  const SizedBox(height: 12),
                  Text("Geçerlilik Süresi:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                  DropdownButton<int>(
                    value: hours,
                    isExpanded: true,
                    dropdownColor: AppColors.card(context),
                    items: const [
                      DropdownMenuItem(value: 3, child: Text("3 Saat")),
                      DropdownMenuItem(value: 6, child: Text("6 Saat")),
                      DropdownMenuItem(value: 12, child: Text("12 Saat")),
                      DropdownMenuItem(value: 24, child: Text("24 Saat (1 Gün)")),
                      DropdownMenuItem(value: 48, child: Text("48 Saat (2 Gün)")),
                    ],
                    onChanged: (val) => setDialogState(() => hours = val ?? 24),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2C402E)),
                onPressed: () async {
                  try {
                    await _dioClient.dio.post('/products/flash-sale/set', data: {
                      'product_id': product.id,
                      'title': titleCtrl.text.trim().isEmpty ? "GÜNÜN FIRSATI ⏳" : titleCtrl.text.trim(),
                      'discounted_price': double.parse(priceCtrl.text.trim()),
                      'duration_hours': hours,
                    });
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("\"${titleCtrl.text.trim()}\" anasayfada yayına alındı! ✨"), backgroundColor: const Color(0xFF839577)),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
                  }
                },
                child: const Text("Fırsatı Başlat", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditProductDialog(ProductModel product) {
    final nameCtrl = TextEditingController(text: product.name);
    final descCtrl = TextEditingController(text: product.description);
    final priceCtrl = TextEditingController(text: product.price.toStringAsFixed(2));
    final stockCtrl = TextEditingController(text: product.stock.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.edit_note, color: Color(0xFF839577)),
            const SizedBox(width: 8),
            Text("Ürün Bilgilerini Düzenle", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Ürün Adı", filled: true)),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Ürün Açıklaması", filled: true)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Fiyat (₺)", filled: true))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Stok Adedi", filled: true))),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577)),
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
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ürün güncellendi! 🌿")));
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Kaydet", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _deleteProduct(ProductModel product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card(context),
        title: Text("Ürünü Sil", style: TextStyle(color: AppColors.text(context))),
        content: Text("\"${product.name}\" ürünü kalıcı olarak silinecek. Emin misiniz?", style: TextStyle(color: AppColors.subtext(context))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text("İptal", style: TextStyle(color: AppColors.subtext(context)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Sil", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _adminService.deleteProduct(product.id);
        _fetchProducts();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("\"${product.name}\" silindi"), backgroundColor: Colors.orange));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF839577)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
              onPressed: _showCreateProductDialog,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Yeni Ürün Ekle", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchProducts,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final product = _products[index];
                final bool lowStock = product.stock <= 3;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(20),
                    border: lowStock ? Border.all(color: Colors.red.withOpacity(0.5), width: 1.5) : null,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 8)],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 55,
                          height: 55,
                          color: isDark ? const Color(0xFF283029) : const Color(0xFFF4F1EA),
                          child: product.images.isNotEmpty ? Image.network('${ApiConstants.baseUrl}${product.images[0]}', fit: BoxFit.cover) : const Icon(Icons.spa, color: Color(0xFF839577)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context)), maxLines: 1),
                            const SizedBox(height: 2),
                            Text("₺${product.price.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF839577))),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: lowStock ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                lowStock ? "⚠️ Kritik Stok: ${product.stock} adet" : "Stok: ${product.stock} adet",
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: lowStock ? Colors.red : Colors.green[800]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(tooltip: "Günün Fırsatı Yap", icon: const Icon(Icons.hourglass_top, color: Colors.amber, size: 22), onPressed: () => _showSetFlashSaleDialog(product)),
                          IconButton(tooltip: "Düzenle", icon: const Icon(Icons.edit_outlined, color: Color(0xFF839577), size: 22), onPressed: () => _showEditProductDialog(product)),
                          IconButton(tooltip: "Sil", icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22), onPressed: () => _deleteProduct(product)),
                        ],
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
// TAB 4: 📢 KİŞİ BAZLI & KARGO BİLDİRİM PANELİ
// ==========================================
class _SendNotificationTab extends StatefulWidget {
  const _SendNotificationTab();
  @override
  State<_SendNotificationTab> createState() => _SendNotificationTabState();
}

class _SendNotificationTabState extends State<_SendNotificationTab> {
  final DioClient _dioClient = DioClient();
  final _titleCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();

  String _targetType = "all";
  int? _selectedUserId;
  List<dynamic> _users = [];
  bool _isLoadingUsers = false;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final res = await _dioClient.get('/admin/users');
      if (res.statusCode == 200) {
        setState(() {
          _users = res.data ?? [];
          if (_users.isNotEmpty) _selectedUserId = _users[0]['id'];
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingUsers = false);
  }

  // Hızlı Kargo & Sipariş Şablonları
  void _applyTemplate(String title, String message) {
    setState(() {
      _titleCtrl.text = title;
      _msgCtrl.text = message;
    });
  }

  Future<void> _sendNotification() async {
    if (_titleCtrl.text.trim().isEmpty || _msgCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen başlık ve mesaj giriniz!"), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isSending = true);
    try {
      final res = await _dioClient.dio.post('/notifications/admin/send', data: {
        'title': _titleCtrl.text.trim(),
        'message': _msgCtrl.text.trim(),
        'target_type': _targetType == "single_user" ? "specific_users" : _targetType,
        'user_ids': (_targetType == "single_user" && _selectedUserId != null) ? [_selectedUserId] : null,
      });

      if (!mounted) return;
      _titleCtrl.clear();
      _msgCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.data['detail'] ?? "Bildirim başarıyla iletildi! 🌿"), backgroundColor: const Color(0xFF839577)));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card(context),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.campaign, color: Color(0xFF839577), size: 28),
                const SizedBox(width: 10),
                Text("Bildirim Gönderim Paneli", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
              ],
            ),
            const SizedBox(height: 20),

            // HEDEF KİTLE SEÇİMİ
            Text("Hedef Kitle:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context))),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _targetType,
              dropdownColor: AppColors.card(context),
              decoration: InputDecoration(filled: true, fillColor: AppColors.chipBg(context), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
              items: const [
                DropdownMenuItem(value: "all", child: Text("📢 Tüm Kullanıcılar")),
                DropdownMenuItem(value: "single_user", child: Text("👤 Belirli Bir Kullanıcıya Özel")),
                DropdownMenuItem(value: "with_orders", child: Text("📦 En Az 1 Siparişi Olanlar")),
                DropdownMenuItem(value: "no_orders", child: Text("✨ Henüz Siparişi Olmayanlar")),
              ],
              onChanged: (val) => setState(() => _targetType = val ?? "all"),
            ),

            // KULLANICI SEÇİM MENÜSÜ (Kişi bazlı seçildiyse)
            if (_targetType == "single_user") ...[
              const SizedBox(height: 14),
              Text("Müşteri Seçin:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text(context))),
              const SizedBox(height: 8),
              _isLoadingUsers
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
                  : DropdownButtonFormField<int>(
                value: _selectedUserId,
                dropdownColor: AppColors.card(context),
                decoration: InputDecoration(filled: true, fillColor: AppColors.chipBg(context), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
                items: _users.map<DropdownMenuItem<int>>((u) {
                  return DropdownMenuItem<int>(
                    value: u['id'],
                    child: Text("${u['name']} (${u['email']})", style: TextStyle(fontSize: 13, color: AppColors.text(context)), overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedUserId = val),
              ),
            ],

            const SizedBox(height: 18),

            // HIZLI KARGO & SİPARİŞ ŞABLONLARI
            Text("⚡ Hızlı Kargo & Sipariş Şablonları:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.subtext(context))),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.local_shipping, size: 16, color: Color(0xFF839577)),
                    label: const Text("🚚 Kargo Yola Çıktı"),
                    onPressed: () => _applyTemplate("Kargonuz Yola Çıktı 🚚", "Sayın müşterimiz, siparişiniz kargo firmasına teslim edilmiştir. En kısa sürede kapınızda olacaktır."),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.inventory_2, size: 16, color: Color(0xFF839577)),
                    label: const Text("📦 Sipariş Hazırlandı"),
                    onPressed: () => _applyTemplate("Siparişiniz Hazırlandı 🌿", "Siparişiniz özenle paketlenmiş olup kargo çıkışı için hazırlanmıştır."),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.card_giftcard, size: 16, color: Color(0xFF839577)),
                    label: const Text("🎁 Özel İndirim"),
                    onPressed: () => _applyTemplate("Size Özel %20 İndirim Kuponu! ✨", "Hesabınıza özel indirim kuponunuz tanımlanmıştır. Keyifli alışverişler dileriz!"),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: "Bildirim Başlığı", hintText: "Örn: Kargonuz Yola Çıktı 🚚", filled: true),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _msgCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Bildirim Mesajı", hintText: "Örn: Siparişiniz kargo firmasına teslim edilmiştir.", filled: true),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                onPressed: _isSending ? null : _sendNotification,
                icon: const Icon(Icons.send, color: Colors.white),
                label: _isSending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("Bildirimi Gönder", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
