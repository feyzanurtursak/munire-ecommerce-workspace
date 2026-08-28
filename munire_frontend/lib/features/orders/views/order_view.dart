import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/network/dio_client.dart';
import '../services/order_service.dart';
import '../../cart/services/cart_service.dart';
import 'order_success_view.dart';
import '../../../core/theme/theme_provider.dart';

// --- KART NUMARASI 4 HANEDE BİR BOŞLUK FORMATLAYICI ---
class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text.replaceAll(' ', '');
    if (text.length > 16) text = text.substring(0, 16);
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) buffer.write(' ');
    }
    return newValue.copyWith(text: buffer.toString(), selection: TextSelection.collapsed(offset: buffer.length));
  }
}

// --- KART AY/YIL (AA/YY) EĞİK ÇİZGİ FORMATLAYICI ---
class CardExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text.replaceAll('/', '');
    if (text.length > 4) text = text.substring(0, 4);
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex == 2 && nonZeroIndex != text.length) buffer.write('/');
    }
    return newValue.copyWith(text: buffer.toString(), selection: TextSelection.collapsed(offset: buffer.length));
  }
}

class OrderView extends StatefulWidget {
  final String? couponCode;
  const OrderView({super.key, this.couponCode});

  @override
  State<OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<OrderView> {
  final OrderService _orderService = OrderService();
  final CartService _cartService = CartService();
  final DioClient _dioClient = DioClient();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Form Kontrolcüleri
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _districtController = TextEditingController();
  final TextEditingController _fullAddressController = TextEditingController();
  final TextEditingController _addressTitleController = TextEditingController(text: "Evim");
  final TextEditingController _noteController = TextEditingController();

  // Kredi Kartı Kontrolcüleri
  final TextEditingController _cardHolderController = TextEditingController();
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cardExpiryController = TextEditingController();
  final TextEditingController _cardCvcController = TextEditingController();

  String _selectedPaymentMethod = 'credit_card';
  bool _agreedToTerms = false;
  bool _saveAddress = true;
  bool _saveCard = false;

  List<Map<String, dynamic>> _savedAddresses = [];
  List<Map<String, String>> _savedCards = [];
  int? _selectedSavedAddressIndex;
  int? _selectedSavedCardIndex;

  bool _isLoadingCart = true;
  bool _isSubmitting = false;
  List<dynamic> _cartItems = [];
  double _subTotal = 0.0;
  double _shippingFee = 49.90;
  double _freeShippingMinAmount = 300.0;
  String _registeredEmail = "";

  final String _bankName = "Ziraat Bankası";
  final String _accountHolder = "Münire Hatun Doğal Yaşam";
  final String _iban = "TR66 0001 0000 0000 0000 0000 01";

  double get _calculatedShipping => _subTotal >= _freeShippingMinAmount ? 0.0 : _shippingFee;
  double get _finalTotal => _subTotal + _calculatedShipping;

  @override
  void initState() {
    super.initState();
    _loadCartSummary();
    _loadStoreSettings();
    _loadSavedUserData();
  }

  Future<void> _loadStoreSettings() async {
    try {
      final res = await _dioClient.dio.get('/profile/store-settings');
      if (res.statusCode == 200 && res.data != null) {
        setState(() {
          _shippingFee = (res.data['shipping_fee'] ?? 49.90).toDouble();
          _freeShippingMinAmount = (res.data['free_shipping_min_amount'] ?? 300.0).toDouble();
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSavedUserData() async {
    try {
      final profileRes = await _dioClient.dio.get('/profile/me');
      if (profileRes.statusCode == 200 && profileRes.data != null) {
        _registeredEmail = profileRes.data['email'] ?? "";
        String fName = profileRes.data['first_name'] ?? "";
        String lName = profileRes.data['last_name'] ?? "";
        if (_fullNameController.text.isEmpty && (fName.isNotEmpty || lName.isNotEmpty)) {
          _fullNameController.text = "$fName $lName".trim();
        }
      }

      // 1. BULUT VERİTABANINDAN ADRESLERİ ÇEK
      final addrRes = await _dioClient.dio.get('/profile/addresses');
      if (addrRes.statusCode == 200 && addrRes.data is List) {
        final List<dynamic> list = addrRes.data;
        _savedAddresses = list.map((e) => Map<String, dynamic>.from(e)).toList();
        if (_savedAddresses.isNotEmpty) {
          _selectedSavedAddressIndex = 0;
        }
      }

      // 2. KAYITLI KARTLARI ÇEK
      String cardKey = _registeredEmail.isNotEmpty ? 'saved_cards_$_registeredEmail' : 'user_saved_cards';
      String? cardJson = await _storage.read(key: cardKey);
      if (cardJson != null) {
        List<dynamic> list = jsonDecode(cardJson);
        _savedCards = list.map((e) => Map<String, String>.from(e)).toList();
      }

      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _loadCartSummary() async {
    setState(() => _isLoadingCart = true);
    try {
      final cartData = await _cartService.getCart();
      final items = cartData['items'] ?? [];
      setState(() {
        _cartItems = items;
        _subTotal = _cartItems.fold(
          0.0,
              (sum, item) => sum + ((item['product']['price'] ?? 0.0) * (item['quantity'] ?? 1)),
        );
        _isLoadingCart = false;
      });
    } catch (e) {
      setState(() => _isLoadingCart = false);
    }
  }

  bool _isValidPhone(String phone) {
    String cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    return cleanPhone.length == 10 || cleanPhone.length == 11;
  }

  void _validateAndProcessOrder() {
    if (_selectedSavedAddressIndex == null) {
      if (_fullNameController.text.trim().isEmpty) {
        _showError('Lütfen Alıcı Ad Soyad giriniz!');
        return;
      }
      if (_phoneController.text.trim().isEmpty || !_isValidPhone(_phoneController.text)) {
        _showError('Lütfen geçerli bir Telefon Numarası giriniz!');
        return;
      }
      if (_cityController.text.trim().isEmpty || _fullAddressController.text.trim().isEmpty) {
        _showError('Lütfen İl/İlçe ve Açık Adres bilgilerinizi giriniz!');
        return;
      }
    }

    if (_selectedPaymentMethod == 'credit_card' && _selectedSavedCardIndex == null) {
      String cleanCard = _cardNumberController.text.replaceAll(RegExp(r'\D'), '');
      if (cleanCard.length < 16 || _cardCvcController.text.trim().length < 3 || _cardExpiryController.text.trim().length < 5) {
        _showError('Lütfen 16 haneli Kart Numarasını, Son Kullanma Tarihini (AA/YY) ve 3 haneli CVC kodunu giriniz!');
        return;
      }
    }

    if (!_agreedToTerms) {
      _showError('Devam etmek için Mesafeli Satış Sözleşmesini onaylamalısınız.');
      return;
    }

    if (_cartItems.isEmpty) {
      _showError('Sepetiniz boş, sipariş oluşturulamaz.');
      return;
    }

    _showSmsVerificationDialog();
  }

  void _showSmsVerificationDialog() {
    final String generatedOtp = (1000 + Random().nextInt(9000)).toString();
    final TextEditingController otpInputController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.card(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.mark_email_read_outlined, color: Color(0xFF839577)),
              SizedBox(width: 8),
              Text("Sipariş Onay Kodu", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Sipariş güvenliğiniz için 4 haneli doğrulama kodunuz:\n\n🔑 Doğrulama Kodu: $generatedOtp",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.text(context)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: otpInputController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold, color: Color(0xFF839577)),
                decoration: InputDecoration(
                  hintText: "••••",
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("İptal", style: TextStyle(color: AppColors.subtext(context))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () {
                if (otpInputController.text.trim() == generatedOtp) {
                  Navigator.pop(context);
                  _submitOrder();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Hatalı doğrulama kodu!"), backgroundColor: Colors.redAccent),
                  );
                }
              },
              child: const Text("Onayla ve Satın Al", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submitOrder() async {
    setState(() => _isSubmitting = true);

    // ADRESİ BULUT VERİTABANINA KAYDET
    if (_selectedSavedAddressIndex == null && _saveAddress) {
      try {
        await _dioClient.dio.post('/profile/addresses', data: {
          'title': _addressTitleController.text.trim().isEmpty ? "Evim" : _addressTitleController.text.trim(),
          'full_name': _fullNameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'city': _cityController.text.trim(),
          'district': _districtController.text.trim(),
          'full_address': _fullAddressController.text.trim(),
        });
      } catch (_) {}
    }

    if (_selectedPaymentMethod == 'credit_card' && _selectedSavedCardIndex == null && _saveCard) {
      String cleanCard = _cardNumberController.text.replaceAll(RegExp(r'\D'), '');
      String masked = "**** **** **** ${cleanCard.substring(cleanCard.length - 4)}";
      final newCard = {
        'holder': _cardHolderController.text.trim(),
        'number': masked,
      };
      _savedCards.add(newCard);
      String cardKey = _registeredEmail.isNotEmpty ? 'saved_cards_$_registeredEmail' : 'user_saved_cards';
      await _storage.write(key: cardKey, value: jsonEncode(_savedCards));
    }

    String addrTitle = _selectedSavedAddressIndex != null ? (_savedAddresses[_selectedSavedAddressIndex!]['title'] ?? "Adres") : _addressTitleController.text.trim();
    String fullName = _selectedSavedAddressIndex != null ? (_savedAddresses[_selectedSavedAddressIndex!]['full_name'] ?? "") : _fullNameController.text.trim();
    String phone = _selectedSavedAddressIndex != null ? (_savedAddresses[_selectedSavedAddressIndex!]['phone'] ?? "") : _phoneController.text.trim();
    String fullAddr = _selectedSavedAddressIndex != null
        ? "${_savedAddresses[_selectedSavedAddressIndex!]['full_address']} ${_savedAddresses[_selectedSavedAddressIndex!]['district']}/${_savedAddresses[_selectedSavedAddressIndex!]['city']}"
        : "${_fullAddressController.text.trim()} ${_districtController.text.trim()}/${_cityController.text.trim()}";

    String paymentName = _selectedPaymentMethod == 'credit_card'
        ? 'Kredi / Banka Kartı (Online Sanal POS)'
        : _selectedPaymentMethod == 'cash_on_delivery'
        ? 'Kapıda Ödeme (Nakit/Kart)'
        : 'Banka Havalesi / EFT';

    String formattedAddress = '''
[$addrTitle] Alıcı: $fullName (Tel: $phone)
Adres: $fullAddr
Ödeme Yöntemi: $paymentName
Sipariş Notunuz: ${_noteController.text.trim().isEmpty ? 'Yok' : _noteController.text.trim()}
'''.trim();

    try {
      final order = await _orderService.createOrder(
        formattedAddress,
        couponCode: widget.couponCode,
      );
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSuccessView(
            orderId: order.id,
            totalAmount: _finalTotal,
            paymentMethod: _selectedPaymentMethod,
            bankName: _bankName,
            accountHolder: _accountHolder,
            iban: _iban,
          ),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppColors.text(context)), onPressed: () => Navigator.pop(context)),
        title: Text("Siparişi Tamamla", style: TextStyle(color: AppColors.text(context), fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoadingCart
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF839577)))
          : SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. TESLİMAT ADRESİ
                    _buildSectionTitle("1. Teslimat Adresi"),
                    const SizedBox(height: 10),

                    if (_savedAddresses.isNotEmpty) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text("+ Yeni Adres Gir"),
                              selected: _selectedSavedAddressIndex == null,
                              selectedColor: const Color(0xFF839577),
                              labelStyle: TextStyle(color: _selectedSavedAddressIndex == null ? Colors.white : AppColors.text(context)),
                              onSelected: (s) => setState(() => _selectedSavedAddressIndex = null),
                            ),
                            const SizedBox(width: 8),
                            ...List.generate(_savedAddresses.length, (idx) {
                              final addr = _savedAddresses[idx];
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text("${addr['title'] ?? 'Adres'} (${addr['city']})"),
                                  selected: _selectedSavedAddressIndex == idx,
                                  selectedColor: const Color(0xFF839577),
                                  labelStyle: TextStyle(color: _selectedSavedAddressIndex == idx ? Colors.white : AppColors.text(context)),
                                  onSelected: (s) => setState(() => _selectedSavedAddressIndex = idx),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (_selectedSavedAddressIndex == null) ...[
                      _buildTextField(_fullNameController, "Teslim Alacak Kişi Ad Soyad", Icons.person_outline),
                      const SizedBox(height: 10),
                      _buildTextField(_phoneController, "Telefon Numarası", Icons.phone_outlined, keyboardType: TextInputType.phone),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _buildTextField(_cityController, "İl", Icons.location_city)),
                          const SizedBox(width: 10),
                          Expanded(child: _buildTextField(_districtController, "İlçe", Icons.map_outlined)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildTextField(_fullAddressController, "Açık Adres (Mahalle, Cadde, No, Daire)", Icons.home_outlined, maxLines: 2),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _buildTextField(_addressTitleController, "Adres Başlığı (Örn: Evim, İşim)", Icons.bookmark_border)),
                          Checkbox(
                            value: _saveAddress,
                            activeColor: const Color(0xFF839577),
                            onChanged: (val) => setState(() => _saveAddress = val ?? true),
                          ),
                          Text("Buluta Kaydet", style: TextStyle(fontSize: 12, color: AppColors.text(context))),
                        ],
                      ),
                    ],

                    const SizedBox(height: 24),

                    // 2. ÖDEME YÖNTEMİ
                    _buildSectionTitle("2. Ödeme Yöntemi"),
                    const SizedBox(height: 10),
                    _buildPaymentMethodOption('credit_card', 'Kredi / Banka Kartı (Online Sanal POS)', Icons.credit_card),
                    _buildPaymentMethodOption('cash_on_delivery', 'Kapıda Ödeme (Nakit / Kredi Kartı)', Icons.local_shipping_outlined),
                    _buildPaymentMethodOption('bank_transfer', 'Banka Havalesi / EFT (IBAN)', Icons.account_balance),

                    // A. KREDİ KARTI ALANI
                    if (_selectedPaymentMethod == 'credit_card') ...[
                      const SizedBox(height: 12),
                      if (_savedCards.isNotEmpty) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: const Text("+ Yeni Kart"),
                                selected: _selectedSavedCardIndex == null,
                                selectedColor: const Color(0xFF839577),
                                labelStyle: TextStyle(color: _selectedSavedCardIndex == null ? Colors.white : AppColors.text(context)),
                                onSelected: (s) => setState(() => _selectedSavedCardIndex = null),
                              ),
                              const SizedBox(width: 8),
                              ...List.generate(_savedCards.length, (idx) {
                                final card = _savedCards[idx];
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(card['number'] ?? '****'),
                                    selected: _selectedSavedCardIndex == idx,
                                    selectedColor: const Color(0xFF839577),
                                    labelStyle: TextStyle(color: _selectedSavedCardIndex == idx ? Colors.white : AppColors.text(context)),
                                    onSelected: (s) => setState(() => _selectedSavedCardIndex = idx),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      if (_selectedSavedCardIndex == null) ...[
                        _buildTextField(_cardHolderController, "Kart Üzerindeki İsim", Icons.person_outline),
                        const SizedBox(height: 10),
                        _buildTextField(
                          _cardNumberController,
                          "Kart Numarası (16 Hane)",
                          Icons.credit_card,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, CardNumberInputFormatter(), LengthLimitingTextInputFormatter(19)],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                _cardExpiryController,
                                "Ay/Yıl (AA/YY)",
                                Icons.date_range,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly, CardExpiryInputFormatter(), LengthLimitingTextInputFormatter(5)],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildTextField(
                                _cardCvcController,
                                "CVC (3 Hane)",
                                Icons.lock_outline,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Checkbox(
                              value: _saveCard,
                              activeColor: const Color(0xFF839577),
                              onChanged: (val) => setState(() => _saveCard = val ?? false),
                            ),
                            Text("Kartımı sonraki alışverişler için kaydet", style: TextStyle(fontSize: 13, color: AppColors.text(context))),
                          ],
                        ),
                      ],
                    ],

                    // B. KAPIDA ÖDEME BİLGİ KUTUSU
                    if (_selectedPaymentMethod == 'cash_on_delivery') ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF839577).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF839577).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.local_shipping, color: Color(0xFF839577), size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Siparişiniz kapınıza geldiğinde nakit veya kredi kartınızla kuryeye güvenle ödeme yapabilirsiniz.",
                                style: TextStyle(fontSize: 13, color: AppColors.text(context), height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // C. HAVALE / EFT IBAN KUTUSU
                    if (_selectedPaymentMethod == 'bank_transfer') ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.card(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF839577), width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.account_balance, color: Color(0xFF839577)),
                                const SizedBox(width: 8),
                                Text("Münire Hatun Banka Bilgileri", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text(context))),
                              ],
                            ),
                            const Divider(height: 20),
                            Text("Banka: $_bankName", style: TextStyle(fontSize: 13, color: AppColors.text(context))),
                            const SizedBox(height: 4),
                            Text("Alıcı: $_accountHolder", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(color: AppColors.chipBg(context), borderRadius: BorderRadius.circular(10)),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(_iban, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5, color: Color(0xFF839577))),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 18, color: Color(0xFF839577)),
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: _iban));
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("IBAN panoya kopyalandı! 📋")));
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "💡 Lütfen havale/EFT açıklamasına Alıcı Ad-Soyad bilginizi yazınız.",
                              style: TextStyle(fontSize: 12, color: AppColors.subtext(context)),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    _buildTextField(_noteController, "Sipariş Notu (İsteğe Bağlı)", Icons.note_outlined, maxLines: 2),

                    const SizedBox(height: 20),

                    // SÖZLEŞME ONAYI
                    Row(
                      children: [
                        Checkbox(
                          value: _agreedToTerms,
                          activeColor: const Color(0xFF839577),
                          onChanged: (val) => setState(() => _agreedToTerms = val ?? false),
                        ),
                        Expanded(
                          child: Text(
                            "Ön Bilgilendirme Koşulları ve Mesafeli Satış Sözleşmesi'ni okudum, onaylıyorum.",
                            style: TextStyle(fontSize: 12, color: AppColors.subtext(context)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // ALT FİYAT VE KARGO DETAY BARI
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 15, offset: const Offset(0, -4))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Ara Toplam:", style: TextStyle(fontSize: 13, color: AppColors.subtext(context))),
                      Text("₺${_subTotal.toStringAsFixed(2)}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text("Kargo Ücreti:", style: TextStyle(fontSize: 13, color: AppColors.subtext(context))),
                          const SizedBox(width: 6),
                          if (_subTotal >= _freeShippingMinAmount)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                              child: Text("${_freeShippingMinAmount.toStringAsFixed(0)}₺ Üzeri Ücretsiz 🌿", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)),
                            ),
                        ],
                      ),
                      Text(
                        _calculatedShipping == 0.0 ? "Ücretsiz" : "₺${_calculatedShipping.toStringAsFixed(2)}",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _calculatedShipping == 0.0 ? Colors.green : AppColors.text(context)),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Ödenecek Toplam:", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                      Text("₺${_finalTotal.toStringAsFixed(2)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF839577))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF839577),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                      ),
                      onPressed: _isSubmitting ? null : _validateAndProcessOrder,
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Siparişi Onayla ve Tamamla", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context)));
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType keyboardType = TextInputType.text, int maxLines = 1, List<TextInputFormatter>? inputFormatters}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.chipBg(context),
        prefixIcon: Icon(icon, color: const Color(0xFF839577)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPaymentMethodOption(String value, String title, IconData icon) {
    bool isSelected = _selectedPaymentMethod == value;
    final isDark = AppColors.isDark(context);

    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF839577).withOpacity(0.1) : AppColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF839577) : (isDark ? Colors.white12 : Colors.grey[300]!), width: isSelected ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? const Color(0xFF839577) : Colors.grey),
            const SizedBox(width: 12),
            Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: AppColors.text(context))),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle, color: Color(0xFF839577), size: 20),
          ],
        ),
      ),
    );
  }
}
