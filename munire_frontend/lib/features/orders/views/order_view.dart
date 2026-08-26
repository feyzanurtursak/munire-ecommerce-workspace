import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/network/dio_client.dart';
import '../services/order_service.dart';
import '../../cart/services/cart_service.dart';
import 'order_success_view.dart';

class OrderView extends StatefulWidget {
  final String? couponCode;
  const OrderView({super.key, this.couponCode});

  @override
  State<OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<OrderView> {
  final OrderService _orderService = OrderService();
  final CartService _cartService = CartService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Form Kontrolcüleri
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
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

  String _selectedPaymentMethod = 'credit_card'; // 'credit_card', 'cash_on_delivery', 'bank_transfer'
  bool _agreedToTerms = false;
  bool _saveAddress = true; // Adresi Sonraki Kullanım İçin Kaydet
  bool _saveCard = false; // Kartı Sonraki Kullanım İçin Kaydet

  // Kayıtlı Adres ve Kart Seçimleri
  List<Map<String, String>> _savedAddresses = [];
  List<Map<String, String>> _savedCards = [];
  int? _selectedSavedAddressIndex;
  int? _selectedSavedCardIndex;

  bool _isLoadingCart = true;
  bool _isSubmitting = false;
  List<dynamic> _cartItems = [];
  double _subTotal = 0.0;
  String _registeredEmail = "";
  @override
  void initState() {
    super.initState();
    _loadCartSummary();
    _loadSavedUserData();
  }
  // Kayıtlı Adres ve Kartları Güvenli Hafızadan Yükle


  Future<void> _loadSavedUserData() async {
    try {
      final dioClient = DioClient();
      final profileRes = await dioClient.get('/profile/me');
      if (profileRes.statusCode == 200 && profileRes.data != null) {
        _registeredEmail = profileRes.data['email'] ?? "";
        String fName = profileRes.data['first_name'] ?? "";
        String lName = profileRes.data['last_name'] ?? "";

        // Form alanlarını kullanıcının bilgileriyle doldur
        if (_fullNameController.text.isEmpty && (fName.isNotEmpty || lName.isNotEmpty)) {
          _fullNameController.text = "$fName $lName".trim();
        }
        _emailController.text = _registeredEmail;
      }

      // Kullanıcıya özel anahtarla adres ve kartları yükle
      String addrKey = _registeredEmail.isNotEmpty ? 'saved_addresses_$_registeredEmail' : 'user_saved_addresses';
      String cardKey = _registeredEmail.isNotEmpty ? 'saved_cards_$_registeredEmail' : 'user_saved_cards';

      String? addrJson = await _storage.read(key: addrKey);
      String? cardJson = await _storage.read(key: cardKey);

      if (addrJson != null) {
        List<dynamic> list = jsonDecode(addrJson);
        _savedAddresses = list.map((e) => Map<String, String>.from(e)).toList();
      }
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

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email.trim());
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
      if (_emailController.text.trim().isEmpty || !_isValidEmail(_emailController.text)) {
        _showError('Lütfen geçerli bir E-Posta adresi giriniz!');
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
      if (cleanCard.length < 16 || _cardCvcController.text.trim().length < 3) {
        _showError('Lütfen 16 haneli Kart Numarasını ve 3 haneli CVC kodunu giriniz!');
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.mark_email_read_outlined, color: Color(0xFF839577)),
              SizedBox(width: 8),
              Text("Telefon Doğrulama", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Siparişinizi tamamlamak için onay kodunu giriniz.", style: TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF4F1EA), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("SMS Doğrulama Kodunuz: ", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Text(generatedOtp, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF839577), letterSpacing: 2)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: otpInputController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 6),
                decoration: InputDecoration(
                  hintText: "0000",
                  counterText: "",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF839577))),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF839577), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
              onPressed: () {
                if (otpInputController.text.trim() == generatedOtp) {
                  Navigator.pop(context);
                  _executeOrderCreation();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hatalı kod!'), backgroundColor: Colors.red));
                }
              },
              child: const Text("Doğrula ve Onayla", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _executeOrderCreation() async {
    setState(() => _isSubmitting = true);

    // Yeni Adres ve Kart Kaydetme Mantığı
    if (_selectedSavedAddressIndex == null && _saveAddress) {
      final newAddr = {
        'title': _addressTitleController.text.trim().isEmpty ? 'Adresim' : _addressTitleController.text.trim(),
        'name': _fullNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'city': _cityController.text.trim(),
        'district': _districtController.text.trim(),
        'address': _fullAddressController.text.trim(),
      };
      _savedAddresses.add(newAddr);
      String addrKey = _registeredEmail.isNotEmpty ? 'saved_addresses_$_registeredEmail' : 'user_saved_addresses';
      await _storage.write(key: addrKey, value: jsonEncode(_savedAddresses));
    }


    // Kullanıcıya özel kart kaydetme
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


    String addrTitle = _selectedSavedAddressIndex != null ? _savedAddresses[_selectedSavedAddressIndex!]['title']! : _addressTitleController.text.trim();
    String fullName = _selectedSavedAddressIndex != null ? _savedAddresses[_selectedSavedAddressIndex!]['name']! : _fullNameController.text.trim();
    String phone = _selectedSavedAddressIndex != null ? _savedAddresses[_selectedSavedAddressIndex!]['phone']! : _phoneController.text.trim();
    String fullAddr = _selectedSavedAddressIndex != null ? "${_savedAddresses[_selectedSavedAddressIndex!]['address']} ${_savedAddresses[_selectedSavedAddressIndex!]['district']}/${_savedAddresses[_selectedSavedAddressIndex!]['city']}" : "${_fullAddressController.text.trim()} ${_districtController.text.trim()}/${_cityController.text.trim()}";

    String paymentName = _selectedPaymentMethod == 'credit_card' ? 'Kredi Kartı' : _selectedPaymentMethod == 'cash_on_delivery' ? 'Kapıda Ödeme' : 'Havale/EFT';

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
        MaterialPageRoute(builder: (_) => OrderSuccessView(orderId: order.id, totalAmount: _subTotal)),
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
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF36312E)), onPressed: () => Navigator.pop(context)),
        title: const Text("Siparişi Tamamla", style: TextStyle(color: Color(0xFF36312E), fontWeight: FontWeight.bold)),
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
                    // KAYITLI ADRES SEÇİMİ VEYA YENİ ADRES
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
                              labelStyle: TextStyle(color: _selectedSavedAddressIndex == null ? Colors.white : const Color(0xFF36312E)),
                              onSelected: (s) => setState(() => _selectedSavedAddressIndex = null),
                            ),
                            const SizedBox(width: 8),
                            ...List.generate(_savedAddresses.length, (idx) {
                              final addr = _savedAddresses[idx];
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ChoiceChip(
                                  label: Text("${addr['title']} (${addr['name']})"),
                                  selected: _selectedSavedAddressIndex == idx,
                                  selectedColor: const Color(0xFF839577),
                                  labelStyle: TextStyle(color: _selectedSavedAddressIndex == idx ? Colors.white : const Color(0xFF36312E)),
                                  onSelected: (s) => setState(() => _selectedSavedAddressIndex = idx),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (_selectedSavedAddressIndex == null) ...[
                      _buildTextField(_addressTitleController, "Adres Başlığı / Türü (Örn: Evim, Yazlık, Ofis)", Icons.bookmark_border),
                      const SizedBox(height: 10),
                      _buildTextField(_fullNameController, "Alıcı Ad Soyad", Icons.person_outline),
                      const SizedBox(height: 10),
                      _buildTextField(_emailController, "E-Posta Adresi", Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                      const SizedBox(height: 10),
                      _buildTextField(_phoneController, "Telefon Numarası (05XX XXX XX XX)", Icons.phone_outlined, keyboardType: TextInputType.phone),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _buildTextField(_cityController, "İl", Icons.location_city)),
                          const SizedBox(width: 10),
                          Expanded(child: _buildTextField(_districtController, "İlçe", Icons.map_outlined)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildTextField(_fullAddressController, "Açık Adres (Mahalle, Sokak, No...)", Icons.home_outlined, maxLines: 3),
                      Row(
                        children: [
                          Checkbox(
                            value: _saveAddress,
                            activeColor: const Color(0xFF839577),
                            onChanged: (val) => setState(() => _saveAddress = val ?? true),
                          ),
                          const Text("Bu adresi sonraki siparişlerim için kaydet", style: TextStyle(fontSize: 12, color: Color(0xFF706B65))),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),

                    // ÖDEME YÖNTEMİ SEÇİMİ
                    _buildSectionTitle("2. Ödeme Yöntemi"),
                    const SizedBox(height: 10),
                    _buildPaymentMethodOption('credit_card', 'Kredi / Banka Kartı', Icons.credit_card),
                    _buildPaymentMethodOption('cash_on_delivery', 'Kapıda Ödeme (Nakit/Kart)', Icons.payments_outlined),
                    _buildPaymentMethodOption('bank_transfer', 'Havale / EFT', Icons.account_balance_outlined),

                    if (_selectedPaymentMethod == 'credit_card') ...[
                      const SizedBox(height: 14),
                      if (_savedCards.isNotEmpty) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: const Text("+ Yeni Kart Gir"),
                                selected: _selectedSavedCardIndex == null,
                                selectedColor: const Color(0xFF839577),
                                labelStyle: TextStyle(color: _selectedSavedCardIndex == null ? Colors.white : const Color(0xFF36312E)),
                                onSelected: (s) => setState(() => _selectedSavedCardIndex = null),
                              ),
                              const SizedBox(width: 8),
                              ...List.generate(_savedCards.length, (idx) {
                                final card = _savedCards[idx];
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: ChoiceChip(
                                    label: Text("${card['holder']} (${card['number']})"),
                                    selected: _selectedSavedCardIndex == idx,
                                    selectedColor: const Color(0xFF839577),
                                    labelStyle: TextStyle(color: _selectedSavedCardIndex == idx ? Colors.white : const Color(0xFF36312E)),
                                    onSelected: (s) => setState(() => _selectedSavedCardIndex = idx),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      if (_selectedSavedCardIndex == null) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Column(
                            children: [
                              _buildTextField(_cardNumberController, "Kart Numarası (16 Haneli)", Icons.credit_card, keyboardType: TextInputType.number),
                              const SizedBox(height: 10),
                              _buildTextField(_cardHolderController, "Kart Üzerindeki İsim", Icons.badge_outlined),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(child: _buildTextField(_cardExpiryController, "SKT (AA/YY)", Icons.calendar_today, keyboardType: TextInputType.datetime)),
                                  const SizedBox(width: 10),
                                  Expanded(child: _buildTextField(_cardCvcController, "CVC / CVV", Icons.lock_clock, keyboardType: TextInputType.number)),
                                ],
                              ),
                              Row(
                                children: [
                                  Checkbox(
                                    value: _saveCard,
                                    activeColor: const Color(0xFF839577),
                                    onChanged: (val) => setState(() => _saveCard = val ?? false),
                                  ),
                                  const Text("Bu kartı sonraki alışverişlerim için kaydet", style: TextStyle(fontSize: 12, color: Color(0xFF706B65))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 24),

                    // SİPARİŞ NOTUNUZ
                    _buildSectionTitle("3. Sipariş Notunuz"),
                    const SizedBox(height: 10),
                    _buildTextField(_noteController, "Siparişinizle ilgili özel notunuz varsa yazabilirsiniz...", Icons.edit_note, maxLines: 2),
                    const SizedBox(height: 20),

                    // SÖZLEŞME ONAYI
                    Row(
                      children: [
                        Checkbox(
                          value: _agreedToTerms,
                          activeColor: const Color(0xFF839577),
                          onChanged: (val) => setState(() => _agreedToTerms = val ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            "Ön Bilgilendirme Formu ve Mesafeli Satış Sözleşmesi'ni okudum, onaylıyorum.",
                            style: TextStyle(fontSize: 12, color: Color(0xFF706B65)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // ALT TOPLAM BAR VE TAMAMLA BUTONU
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, -5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Ödenecek Toplam Tutar:", style: TextStyle(fontSize: 15, color: Colors.grey)),
                      Text("₺${_subTotal.toStringAsFixed(2)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF36312E))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF839577),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
    return Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF36312E)));
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return TextField(
      controller: _emailController,
      readOnly: true, // Kullanıcı değiştiremez, hesap e-postasıyla sabit kalır
      decoration: InputDecoration(
        labelText: "Kayıtlı E-Posta Adresiniz",
        filled: true,
        fillColor: const Color(0xFFEBE8DF),
        prefixIcon: const Icon(Icons.verified_user_outlined, color: Color(0xFF839577)),
        suffixIcon: const Icon(Icons.lock_outline, size: 18, color: Colors.grey),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPaymentMethodOption(String value, String title, IconData icon) {
    bool isSelected = _selectedPaymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF839577).withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF839577) : Colors.grey[300]!, width: isSelected ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? const Color(0xFF839577) : Colors.grey),
            const SizedBox(width: 12),
            Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF36312E))),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle, color: Color(0xFF839577), size: 20),
          ],
        ),
      ),
    );
  }
}